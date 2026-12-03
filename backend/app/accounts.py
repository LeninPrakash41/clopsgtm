"""Organization, authentication, workspace settings, and billing APIs."""
from datetime import datetime, timedelta, timezone
from hashlib import pbkdf2_hmac, sha256
import base64, hashlib, hmac, json, secrets, urllib.request
from fastapi import APIRouter, Depends, HTTPException, Request
from pydantic import BaseModel, EmailStr, Field
from sqlalchemy.orm import Session
from cryptography.fernet import Fernet, InvalidToken
from . import models
from .db import SessionLocal, settings, get_db

router = APIRouter(prefix="/api")
PLAN_CATALOG = {
    "free": {"name": "Free", "price": 0, "outcome": "Map your market and create your first GTM plan", "agents": 5, "competitors": 3, "seats": 2},
    "launch": {"name": "Launch", "price": 499900, "outcome": "Launch with a validated audience and focused campaign", "agents": 5, "competitors": 10, "seats": 5},
    "growth": {"name": "Growth", "price": 1499900, "outcome": "Turn competitive signals into repeatable pipeline growth", "agents": 15, "competitors": 50, "seats": 15},
    "scale": {"name": "Scale", "price": 4999900, "outcome": "Coordinate GTM across teams, markets, and product lines", "agents": 50, "competitors": 250, "seats": 50},
}

class RegisterBody(BaseModel):
    organization_name: str = Field(min_length=2, max_length=180)
    full_name: str = Field(min_length=2, max_length=160)
    email: EmailStr
    password: str = Field(min_length=10, max_length=128)
    website_url: str = Field(min_length=4, max_length=500)

class LoginBody(BaseModel):
    email: str
    password: str

class PasswordChangeBody(BaseModel):
    current_password: str
    new_password: str = Field(min_length=10, max_length=128)

class DeleteAccountBody(BaseModel):
    password: str = Field(min_length=1, max_length=128)

class InviteBody(BaseModel):
    email: EmailStr
    role: str = "member"

class AcceptInviteBody(BaseModel):
    token: str
    full_name: str = Field(min_length=2, max_length=160)
    password: str = Field(min_length=10, max_length=128)

class SecretBody(BaseModel):
    provider: str
    label: str
    secret: str

class CheckoutBody(BaseModel):
    plan_code: str
    billing_cycle: str = "monthly"
    method: str

class BankReferenceBody(BaseModel):
    reference: str = Field(min_length=3, max_length=180)


def hash_password(password: str) -> str:
    salt = secrets.token_bytes(16)
    digest = pbkdf2_hmac("sha256", password.encode(), salt, 310_000)
    return base64.urlsafe_b64encode(salt + digest).decode()

def verify_password(password: str, encoded: str) -> bool:
    try:
        raw = base64.urlsafe_b64decode(encoded.encode())
        return hmac.compare_digest(raw[16:], pbkdf2_hmac("sha256", password.encode(), raw[:16], 310_000))
    except Exception:
        return False

def make_token(user_id: int) -> str:
    payload = base64.urlsafe_b64encode(json.dumps({"uid": user_id, "exp": int((datetime.now(timezone.utc) + timedelta(days=7)).timestamp())}).encode()).decode().rstrip("=")
    signature = hmac.new(settings.app_secret.encode(), payload.encode(), hashlib.sha256).hexdigest()
    return f"{payload}.{signature}"

def token_user(token: str, db: Session):
    try:
        payload, signature = token.split(".", 1)
        expected = hmac.new(settings.app_secret.encode(), payload.encode(), hashlib.sha256).hexdigest()
        if not hmac.compare_digest(signature, expected): raise ValueError()
        data = json.loads(base64.urlsafe_b64decode(payload + "=="))
        if data["exp"] < datetime.now(timezone.utc).timestamp(): raise ValueError()
        user = db.get(models.User, int(data["uid"]))
        if not user: raise ValueError()
        return user
    except Exception:
        raise HTTPException(status_code=401, detail="Session expired. Please sign in again.")

def user_org(user, db):
    membership = db.query(models.Membership).filter_by(user_id=user.id).first()
    return membership.organization_id if membership else None

def account_payload(user, db):
    membership = db.query(models.Membership).filter_by(user_id=user.id).first()
    org = db.get(models.Organization, membership.organization_id) if membership else None
    subscription = db.query(models.Subscription).filter_by(organization_id=org.id).first() if org else None
    return {"token": make_token(user.id), "user": {"id": user.id, "email": user.email, "full_name": user.full_name, "superadmin": user.superadmin}, "organization": {"id": org.id, "name": org.name} if org else None, "role": membership.role if membership else "superadmin", "subscription": {"plan_code": subscription.plan_code, "status": subscription.status} if subscription else None}

def encryptor():
    source = (settings.encryption_key or settings.app_secret).encode()
    key = base64.urlsafe_b64encode(sha256(source).digest())
    return Fernet(key)

def seed_plan_catalog(db):
    for code, plan in PLAN_CATALOG.items():
        if not db.get(models.PlanPackage, code):
            db.add(models.PlanPackage(code=code, name=plan["name"], price_paise=plan["price"], currency="INR", outcome=plan["outcome"], limits={"agents":plan["agents"],"competitors":plan["competitors"],"seats":plan["seats"]}, active=True))
    db.commit()

def package_record(row):
    return {"code":row.code,"name":row.name,"price":row.price_paise,"price_rupees":row.price_paise//100,"currency":row.currency,"outcome":row.outcome,**(row.limits or {}),"active":row.active}

@router.post("/auth/register", status_code=201)
def register(body: RegisterBody, db: Session = Depends(get_db)):
    email = str(body.email).lower()
    if db.query(models.User).filter_by(email=email).first(): raise HTTPException(409, "An account with this email already exists.")
    org = models.Organization(name=body.organization_name.strip())
    # Public registration must never grant superadmin privileges. Bootstrap superadmins are
    # created only by the one-time startup seed from SUPERADMIN_EMAIL/PASSWORD.
    user = models.User(email=email, full_name=body.full_name.strip(), password_hash=hash_password(body.password), superadmin=False)
    db.add_all([org, user]); db.flush()
    db.add(models.Membership(user_id=user.id, organization_id=org.id, role="owner"))
    db.add(models.Subscription(organization_id=org.id, plan_code="free", status="active"))
    website = body.website_url.strip()
    if not website.startswith(("http://", "https://")): website = "https://" + website
    company = models.Company(name=org.name, website_url=website, organization_id=org.id)
    db.add(company); db.flush()
    from .main import initialize_agent_defaults
    initialize_agent_defaults(db, company.id)
    db.commit(); db.refresh(user)
    return account_payload(user, db)

@router.post("/auth/login")
def login(body: LoginBody, db: Session = Depends(get_db)):
    user = db.query(models.User).filter_by(email=str(body.email).lower()).first()
    if not user or not verify_password(body.password, user.password_hash): raise HTTPException(401, "Email or password is incorrect.")
    return account_payload(user, db)

@router.get("/auth/me")
def me(request: Request, db: Session = Depends(get_db)):
    user = getattr(request.state, "user", None)
    if not user: raise HTTPException(401, "Please sign in.")
    return account_payload(user, db)

@router.post("/auth/change-password")
def change_password(request: Request, body: PasswordChangeBody, db: Session = Depends(get_db)):
    user = getattr(request.state, "user", None)
    if not user or not verify_password(body.current_password, user.password_hash): raise HTTPException(400, "Current password is incorrect.")
    user.password_hash = hash_password(body.new_password); db.commit()
    return {"status": "updated"}

@router.post("/auth/delete-account")
def delete_account(request: Request, body: DeleteAccountBody, db: Session = Depends(get_db)):
    state_user = getattr(request.state, "user", None)
    user = db.get(models.User, state_user.id) if state_user else None
    if not user or not verify_password(body.password, user.password_hash):
        raise HTTPException(400, "Password is incorrect.")
    if user.superadmin:
        raise HTTPException(400, "Superadmin accounts cannot be deleted here.")

    memberships = db.query(models.Membership).filter_by(user_id=user.id).all()
    solo_org_ids: list[int] = []
    shared_memberships: list[models.Membership] = []
    for membership in memberships:
        other_members = (
            db.query(models.Membership)
            .filter(
                models.Membership.organization_id == membership.organization_id,
                models.Membership.user_id != user.id,
            )
            .all()
        )
        if not other_members:
            solo_org_ids.append(membership.organization_id)
        elif membership.role == "owner" and not any(m.role == "owner" for m in other_members):
            raise HTTPException(
                409,
                "Transfer organization ownership to another member before deleting your account.",
            )
        else:
            shared_memberships.append(membership)

    db.query(models.ExecutionApproval).filter_by(created_by=user.id).update({"created_by": None})
    db.query(models.ExecutionApproval).filter_by(approved_by=user.id).update({"approved_by": None})
    for membership in shared_memberships:
        db.delete(membership)
    for org_id in solo_org_ids:
        org = db.get(models.Organization, org_id)
        if org:
            db.delete(org)
    db.flush()
    db.expire(user)
    db.delete(user)
    db.commit()
    return {"status": "deleted"}

@router.get("/plans/catalog")
def plan_catalog(db: Session = Depends(get_db)):
    rows=db.query(models.PlanPackage).filter_by(active=True).order_by(models.PlanPackage.price_paise.asc()).all()
    return [package_record(row) for row in rows] if rows else [{"code": key, **value, "currency": "INR", "price_rupees": value["price"] // 100} for key, value in PLAN_CATALOG.items()]

@router.get("/admin/plans")
def admin_plans(request:Request,db:Session=Depends(get_db)):
    require_superadmin(request)
    return [package_record(row) for row in db.query(models.PlanPackage).order_by(models.PlanPackage.price_paise.asc()).all()]

@router.patch("/admin/plans/{code}")
def update_package(code:str,request:Request,body:dict,db:Session=Depends(get_db)):
    require_superadmin(request)
    row=db.get(models.PlanPackage,code)
    if not row: raise HTTPException(404,"Plan package not found.")
    for field in ("name","outcome","active"):
        if field in body: setattr(row,field,body[field])
    if "price_rupees" in body: row.price_paise=max(0,int(body["price_rupees"])*100)
    if code == "free": row.price_paise=0; row.active=True
    if "agents" in body or "competitors" in body or "seats" in body:
        limits=dict(row.limits or {})
        for field in ("agents","competitors","seats"):
            if field in body: limits[field]=max(1,int(body[field]))
        row.limits=limits
    db.commit(); db.refresh(row)
    return package_record(row)

@router.post("/admin/plans",status_code=201)
def create_package(request:Request,body:dict,db:Session=Depends(get_db)):
    require_superadmin(request)
    code="".join(ch for ch in str(body.get("code","")).lower() if ch.isalnum() or ch=="-")
    if len(code)<2 or db.get(models.PlanPackage,code): raise HTTPException(409,"Enter a unique package code.")
    row=models.PlanPackage(code=code,name=str(body.get("name","New plan"))[:100],price_paise=max(0,int(body.get("price_rupees",0))*100),currency="INR",outcome=str(body.get("outcome","")),limits={field:max(1,int(body.get(field,1))) for field in ("agents","competitors","seats")},active=True)
    db.add(row);db.commit();db.refresh(row);return package_record(row)

@router.delete("/admin/plans/{code}")
def archive_package(code:str,request:Request,db:Session=Depends(get_db)):
    require_superadmin(request)
    row=db.get(models.PlanPackage,code)
    if not row: raise HTTPException(404,"Plan package not found.")
    if code=="free": raise HTTPException(400,"The Free plan cannot be archived.")
    row.active=False;db.commit();return {"status":"archived","code":code}

@router.get("/organization")
def organization(request: Request, db: Session = Depends(get_db)):
    org_id = request.state.organization_id
    org = db.get(models.Organization, org_id)
    subscription = db.query(models.Subscription).filter_by(organization_id=org_id).first()
    members = db.query(models.Membership, models.User).join(models.User).filter(models.Membership.organization_id == org_id).all()
    return {"organization": {"id": org.id, "name": org.name}, "role": request.state.membership_role, "subscription": {"plan_code": subscription.plan_code, "status": subscription.status}, "members": [{"id": m.id, "email": u.email, "full_name": u.full_name, "role": m.role} for m,u in members]}

@router.post("/team/invites", status_code=201)
def invite(request: Request, body: InviteBody, db: Session = Depends(get_db)):
    if request.state.membership_role not in ("owner", "admin"): raise HTTPException(403, "Only organization admins can invite team members.")
    sub = db.query(models.Subscription).filter_by(organization_id=request.state.organization_id).first()
    package=db.get(models.PlanPackage,sub.plan_code) if sub else None
    plan={"name":package.name,"seats":(package.limits or {}).get("seats",2)} if package else PLAN_CATALOG.get(sub.plan_code if sub else "free", PLAN_CATALOG["free"])
    seats = db.query(models.Membership).filter_by(organization_id=request.state.organization_id).count() + db.query(models.TeamInvite).filter(models.TeamInvite.organization_id == request.state.organization_id, models.TeamInvite.accepted_at.is_(None), models.TeamInvite.expires_at > datetime.now(timezone.utc)).count()
    if seats >= plan["seats"]: raise HTTPException(402, f"Your {plan['name']} plan includes {plan['seats']} team seats. Upgrade to invite more people.")
    email = str(body.email).lower()
    existing = db.query(models.User).filter_by(email=email).first()
    if existing and db.query(models.Membership).filter_by(user_id=existing.id, organization_id=request.state.organization_id).first(): raise HTTPException(409, "This person is already a member.")
    raw = secrets.token_urlsafe(32)
    invitation = models.TeamInvite(organization_id=request.state.organization_id, email=email, role=body.role if body.role in ("admin", "member", "viewer") else "member", token_hash=sha256(raw.encode()).hexdigest(), expires_at=datetime.now(timezone.utc)+timedelta(days=7))
    db.add(invitation); db.commit()
    return {"id": invitation.id, "email": email, "role": invitation.role, "status": "pending", "invite_token": raw, "expires_at": invitation.expires_at, "delivery": "Copy and share the invite link; email delivery requires mail configuration."}

@router.get("/team/invites")
def list_invites(request: Request, db: Session = Depends(get_db)):
    rows = db.query(models.TeamInvite).filter(models.TeamInvite.organization_id == request.state.organization_id, models.TeamInvite.accepted_at.is_(None), models.TeamInvite.expires_at > datetime.now(timezone.utc)).order_by(models.TeamInvite.id.desc()).all()
    return [{"id": row.id, "email": row.email, "role": row.role, "expires_at": row.expires_at} for row in rows]

@router.post("/auth/accept-invite")
def accept_invite(body: AcceptInviteBody, db: Session = Depends(get_db)):
    invite = db.query(models.TeamInvite).filter_by(token_hash=sha256(body.token.encode()).hexdigest()).first()
    if not invite or invite.accepted_at or invite.expires_at < datetime.now(timezone.utc): raise HTTPException(400, "This invite is invalid or expired.")
    user = db.query(models.User).filter_by(email=invite.email).first()
    if not user:
        user = models.User(email=invite.email, full_name=body.full_name.strip(), password_hash=hash_password(body.password)); db.add(user); db.flush()
    if not db.query(models.Membership).filter_by(user_id=user.id, organization_id=invite.organization_id).first(): db.add(models.Membership(user_id=user.id, organization_id=invite.organization_id, role=invite.role))
    invite.accepted_at = datetime.now(timezone.utc); db.commit()
    return account_payload(user, db)

@router.get("/settings/api-keys")
def list_secrets(request: Request, db: Session = Depends(get_db)):
    rows = db.query(models.OrganizationSecret).filter_by(organization_id=request.state.organization_id).all()
    return [{"id": row.id, "provider": row.provider, "label": row.label, "hint": row.secret_hint, "created_at": row.created_at} for row in rows]

@router.post("/settings/api-keys", status_code=201)
def save_secret(request: Request, body: SecretBody, db: Session = Depends(get_db)):
    if request.state.membership_role not in ("owner", "admin"): raise HTTPException(403, "Only organization admins can manage API keys.")
    provider = body.provider.strip().lower()
    if provider not in ("openai", "anthropic", "razorpay", "resend", "apollo", "hunter"): raise HTTPException(422, "Unsupported API provider.")
    row = models.OrganizationSecret(organization_id=request.state.organization_id, provider=provider, label=body.label[:120], secret_ciphertext=encryptor().encrypt(body.secret.encode()).decode(), secret_hint=body.secret[-4:])
    db.add(row); db.commit(); db.refresh(row)
    return {"id": row.id, "provider": row.provider, "label": row.label, "hint": row.secret_hint}

@router.delete("/settings/api-keys/{secret_id}", status_code=204)
def delete_secret(secret_id: int, request: Request, db: Session = Depends(get_db)):
    if request.state.membership_role not in ("owner", "admin"): raise HTTPException(403, "Only organization admins can manage API keys.")
    row = db.query(models.OrganizationSecret).filter_by(id=secret_id, organization_id=request.state.organization_id).first()
    if not row: raise HTTPException(404, "API key not found.")
    db.delete(row); db.commit()

@router.get("/billing")
def billing(request: Request, db: Session = Depends(get_db)):
    org_id=request.state.organization_id; sub=db.query(models.Subscription).filter_by(organization_id=org_id).first()
    rows=db.query(models.PaymentTransaction).filter_by(organization_id=org_id).order_by(models.PaymentTransaction.created_at.desc()).all()
    return {"subscription":{"plan_code":sub.plan_code,"status":sub.status,"billing_cycle":sub.billing_cycle},"transactions":[{"id":r.id,"plan_code":r.plan_code,"amount_paise":r.amount_paise,"currency":r.currency,"method":r.method,"status":r.status,"reference":r.reference,"created_at":r.created_at} for r in rows],"bank_instructions":settings.bank_transfer_instructions,"razorpay_configured":bool(settings.razorpay_key_id and settings.razorpay_key_secret)}

@router.post("/billing/checkout", status_code=201)
def checkout(request: Request, body: CheckoutBody, db: Session = Depends(get_db)):
    if request.state.membership_role not in ("owner", "admin"): raise HTTPException(403, "Only organization admins can change billing.")
    plan=db.get(models.PlanPackage,body.plan_code)
    if not plan or not plan.active or body.plan_code == "free": raise HTTPException(422,"Choose an active paid plan.")
    amount=plan.price_paise*(12 if body.billing_cycle=="yearly" else 1)
    if body.method == "bank":
        row=models.PaymentTransaction(organization_id=request.state.organization_id,plan_code=body.plan_code,amount_paise=amount,method="bank",status="pending"); db.add(row); db.commit(); db.refresh(row)
        return {"transaction_id":row.id,"status":"pending","instructions":settings.bank_transfer_instructions}
    if body.method != "razorpay": raise HTTPException(422,"Select Razorpay or bank transfer.")
    if not (settings.razorpay_key_id and settings.razorpay_key_secret): raise HTTPException(503,"Razorpay is not configured. Use bank transfer or add Razorpay credentials in environment settings.")
    credentials=base64.b64encode(f"{settings.razorpay_key_id}:{settings.razorpay_key_secret}".encode()).decode()
    data=json.dumps({"amount":amount,"currency":"INR","receipt":f"org-{request.state.organization_id}-{secrets.token_hex(4)}"}).encode()
    req=urllib.request.Request("https://api.razorpay.com/v1/orders",data=data,headers={"Authorization":f"Basic {credentials}","Content-Type":"application/json"})
    try:
        with urllib.request.urlopen(req,timeout=15) as resp: order=json.loads(resp.read())
    except Exception as exc: raise HTTPException(502,"Razorpay could not create an order.") from exc
    row=models.PaymentTransaction(organization_id=request.state.organization_id,plan_code=body.plan_code,amount_paise=amount,method="razorpay",status="pending",provider_order_id=order["id"]); db.add(row); db.commit(); db.refresh(row)
    return {"transaction_id":row.id,"order_id":order["id"],"key_id":settings.razorpay_key_id,"amount":amount,"currency":"INR"}

@router.post("/billing/bank-reference/{transaction_id}")
def bank_reference(transaction_id:int,request:Request,body:BankReferenceBody,db:Session=Depends(get_db)):
    row=db.query(models.PaymentTransaction).filter_by(id=transaction_id,organization_id=request.state.organization_id,method="bank",status="pending").first()
    if not row: raise HTTPException(404,"Pending bank transfer not found.")
    row.reference=body.reference; db.commit(); return {"status":"pending","reference":row.reference}

@router.post("/billing/razorpay/verify")
def verify_razorpay(request:Request,body:dict,db:Session=Depends(get_db)):
    transaction=db.query(models.PaymentTransaction).filter_by(id=body.get("transaction_id"),organization_id=request.state.organization_id,method="razorpay",status="pending").first()
    if not transaction: raise HTTPException(404,"Payment order not found.")
    signed=f"{transaction.provider_order_id}|{body.get('razorpay_payment_id','')}".encode()
    expected=hmac.new((settings.razorpay_key_secret or "").encode(),signed,hashlib.sha256).hexdigest()
    if not hmac.compare_digest(expected,str(body.get("razorpay_signature",""))): raise HTTPException(400,"Payment signature could not be verified.")
    transaction.status="paid"; transaction.provider_payment_id=body["razorpay_payment_id"]
    sub=db.query(models.Subscription).filter_by(organization_id=request.state.organization_id).first(); sub.plan_code=transaction.plan_code; sub.status="active"; db.commit()
    return {"status":"paid","plan_code":sub.plan_code}

def require_superadmin(request: Request):
    if not getattr(request.state,"user",None) or not request.state.user.superadmin: raise HTTPException(403,"Superadmin access required.")

@router.get("/admin/tenants")
def admin_tenants(request:Request,db:Session=Depends(get_db)):
    require_superadmin(request)
    orgs=db.query(models.Organization).order_by(models.Organization.created_at.desc()).all()
    return [{"id":o.id,"name":o.name,"members":db.query(models.Membership).filter_by(organization_id=o.id).count(),"subscription":(lambda s:{"plan_code":s.plan_code,"status":s.status} if s else None)(db.query(models.Subscription).filter_by(organization_id=o.id).first())} for o in orgs]

@router.patch("/admin/tenants/{org_id}/plan")
def admin_assign_plan(org_id:int,request:Request,body:dict,db:Session=Depends(get_db)):
    require_superadmin(request)
    package=db.get(models.PlanPackage,body.get("plan_code"))
    if not package or not package.active: raise HTTPException(422,"Unknown or inactive plan.")
    sub=db.query(models.Subscription).filter_by(organization_id=org_id).first()
    if not sub: raise HTTPException(404,"Tenant subscription not found.")
    sub.plan_code=body["plan_code"]; sub.status="active"; db.commit(); return {"organization_id":org_id,"plan_code":sub.plan_code,"status":sub.status}

@router.get("/admin/transactions")
def admin_transactions(request:Request,db:Session=Depends(get_db)):
    require_superadmin(request)
    rows=db.query(models.PaymentTransaction).order_by(models.PaymentTransaction.created_at.desc()).all()
    return [{"id":r.id,"organization_id":r.organization_id,"organization":db.get(models.Organization,r.organization_id).name,"plan_code":r.plan_code,"amount_paise":r.amount_paise,"method":r.method,"status":r.status,"reference":r.reference,"created_at":r.created_at} for r in rows]

@router.patch("/admin/transactions/{transaction_id}")
def admin_review_transaction(transaction_id:int,request:Request,body:dict,db:Session=Depends(get_db)):
    require_superadmin(request)
    row=db.get(models.PaymentTransaction,transaction_id)
    if not row: raise HTTPException(404,"Transaction not found.")
    if body.get("status") not in ("paid","rejected"): raise HTTPException(422,"Set status to paid or rejected.")
    row.status=body["status"]
    if row.status=="paid":
        sub=db.query(models.Subscription).filter_by(organization_id=row.organization_id).first(); sub.plan_code=row.plan_code; sub.status="active"
    db.commit(); return {"id":row.id,"status":row.status}

async def auth_and_tenant_middleware(request: Request, call_next):
    path=request.url.path
    if request.method == "OPTIONS":
        return await call_next(request)
    if path == "/health" or path in ("/api/auth/login","/api/auth/register","/api/auth/accept-invite","/api/plans/catalog") or not path.startswith("/api/"):
        return await call_next(request)
    authorization=request.headers.get("authorization","")
    if not authorization.startswith("Bearer "):
        from starlette.responses import JSONResponse
        return JSONResponse({"detail":"Please sign in to continue."},status_code=401)
    db=SessionLocal()
    try:
        user=token_user(authorization[7:],db)
        membership=db.query(models.Membership).filter_by(user_id=user.id).first()
        request.state.user=user
        request.state.organization_id=membership.organization_id if membership else None
        request.state.membership_role=membership.role if membership else "superadmin"
        if request.state.membership_role == "viewer" and request.method not in ("GET", "HEAD", "OPTIONS") and path != "/api/auth/delete-account":
            from starlette.responses import JSONResponse
            return JSONResponse({"detail":"Viewer access is read-only."},status_code=403)
        if path.startswith("/api/admin/"):
            require_superadmin(request)
        elif path.startswith("/api/auth/me") or path.startswith("/api/auth/delete-account") or path.startswith("/api/plans/catalog"):
            pass
        elif request.state.organization_id is None:
            from starlette.responses import JSONResponse
            return JSONResponse({"detail":"No organization is assigned to this account."},status_code=403)
        else:
            parts=path.strip("/").split("/")
            company_id=None
            if len(parts)>2 and parts[1]=="companies" and parts[2].isdigit(): company_id=int(parts[2])
            elif len(parts)>2 and parts[1] in {"research","competitors","plans","agents","knowledge","workflows","workflow-runs","signals","gtm-artifacts"} and parts[2].isdigit():
                modelmap={"research":models.ResearchRun,"competitors":models.Competitor,"plans":models.GTMPlan,"agents":models.Agent,"knowledge":models.KnowledgeEntry,"workflows":models.GTMWorkflow,"workflow-runs":models.WorkflowRun,"signals":models.MarketSignal,"gtm-artifacts":models.GTMArtifact}
                row=db.get(modelmap[parts[1]],int(parts[2]))
                if row:
                    if parts[1]=="workflow-runs": row=db.get(models.GTMWorkflow,row.workflow_id)
                    company_id=getattr(row,"company_id",None)
                    if parts[1]=="signals":
                        competitor=db.get(models.Competitor,row.competitor_id); company_id=competitor.company_id if competitor else None
            if company_id is not None:
                company=db.get(models.Company,company_id)
                if not company or company.organization_id!=request.state.organization_id:
                    from starlette.responses import JSONResponse
                    return JSONResponse({"detail":"Workspace not found in this organization."},status_code=404)
        return await call_next(request)
    except HTTPException as exc:
        from starlette.responses import JSONResponse
        return JSONResponse({"detail":exc.detail},status_code=exc.status_code)
    finally:
        db.close()
