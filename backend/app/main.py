from fastapi import Depends, FastAPI, HTTPException, Response, Request
from fastapi.middleware.cors import CORSMiddleware
from datetime import datetime, timezone
import json
import re
import urllib.request
import urllib.parse
import socket
import threading
import time
import secrets
import hashlib
import hmac
import re
import ipaddress
from cryptography.fernet import InvalidToken
from html.parser import HTMLParser
from sqlalchemy.orm import Session
from .db import Base, engine, get_db, SessionLocal
from . import models, schemas
from .db import settings
from .accounts import router as accounts_router, auth_and_tenant_middleware, encryptor, PLAN_CATALOG, seed_plan_catalog, hash_password
from sqlalchemy import text

Base.metadata.create_all(bind=engine)
with engine.begin() as connection:
    connection.execute(text("ALTER TABLE companies ADD COLUMN IF NOT EXISTS organization_id INTEGER REFERENCES organizations(id) ON DELETE CASCADE"))
    connection.execute(text("ALTER TABLE agents ADD COLUMN IF NOT EXISTS last_scheduled_at TIMESTAMPTZ"))
    connection.execute(text("ALTER TABLE webhook_subscriptions ALTER COLUMN secret TYPE TEXT"))
with SessionLocal() as startup_db:
    seed_plan_catalog(startup_db)
    startup_db.query(models.OrganizationSecret).filter(models.OrganizationSecret.provider.notin_(("openai","anthropic","razorpay","apollo","hunter","resend"))).delete(synchronize_session=False)
    startup_db.commit()

app = FastAPI(title="Clops GTM API", version="0.2.0", description="Company, research, strategy, agent, and competitor workspace API")
app.add_middleware(
    CORSMiddleware,
    allow_origins=[origin.strip() for origin in settings.cors_origins.split(",") if origin.strip()],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)
app.middleware("http")(auth_and_tenant_middleware)
app.include_router(accounts_router)


def require_company(db: Session, company_id: int):
    company = db.get(models.Company, company_id)
    if not company:
        raise HTTPException(status_code=404, detail="Company not found")
    return company


def require_child(db: Session, model, child_id: int, company_id: int | None = None):
    item = db.get(model, child_id)
    if not item or (company_id is not None and getattr(item, "company_id", None) != company_id):
        raise HTTPException(status_code=404, detail="Record not found")
    return item


def apply_patch(item, payload):
    for key, value in payload.model_dump(exclude_unset=True).items():
        if value is not None:
            setattr(item, key, str(value) if key in {"website_url", "source_url"} else value)


def save(db: Session, item):
    db.add(item)
    db.commit()
    db.refresh(item)
    return item


def enforce_plan_limit(db: Session, company: models.Company, resource: str, current_count: int):
    subscription = db.query(models.Subscription).filter_by(organization_id=company.organization_id).first()
    package = db.get(models.PlanPackage, subscription.plan_code) if subscription else None
    plan = {"name": package.name, **(package.limits or {})} if package else PLAN_CATALOG.get(subscription.plan_code if subscription else "free", PLAN_CATALOG["free"])
    limit = plan.get(resource, PLAN_CATALOG["free"][resource])
    if current_count >= limit:
        raise HTTPException(status_code=402, detail=f"Your {plan['name']} plan includes {limit} {resource}. Upgrade from Billing to add more.")


DEFAULT_AGENTS = [
    {
        "name": "Market & ICP Analyst", "role": "research", "schedule": "weekly",
        "description": "Map your category, customer segments, buyer needs, and market opportunities.",
        "instructions": "Start with the company website and product. Identify the category, core customer problems, likely buyer and user, ideal customer profile, adjacent segments, market trends, and evidence gaps. Separate sourced observations from hypotheses. Return concise findings with source links and practical implications for the go-to-market plan.",
    },
    {
        "name": "GTM Strategist", "role": "strategist", "schedule": "manual",
        "description": "Turn market understanding into positioning and a focused go-to-market plan.",
        "instructions": "Use the company website, market research, and competitor signals to shape positioning, value proposition, ideal customer profile, differentiation, pricing considerations, and go-to-market priorities. Call out assumptions. Recommend the next three actions and explain why they matter.",
    },
    {
        "name": "Competitor Intelligence", "role": "monitor", "schedule": "daily",
        "description": "Track competitor products, pricing, positioning, and public announcements.",
        "instructions": "Monitor the competitor list for meaningful changes to product pages, feature sets, pricing, positioning, customer proof, and public announcements. Record the observed change, date, source URL, likely customer impact, and confidence. Avoid treating an unverified change as fact.",
    },
    {
        "name": "Product Launch Planner", "role": "launch_planner", "schedule": "manual",
        "description": "Build a launch sequence with messaging, channels, milestones, and owners.",
        "instructions": "Create a practical product launch plan based on the product, target audience, and positioning. Organize work into pre-launch, launch week, and post-launch. Include messaging, channel tactics, milestones, success measures, and dependencies. Keep the first launch focused and achievable for a small team.",
    },
    {
        "name": "Growth Experiment Analyst", "role": "growth_analyst", "schedule": "weekly",
        "description": "Find growth opportunities and turn them into measurable experiments.",
        "instructions": "Review the go-to-market plan and company context to suggest measurable growth experiments across acquisition, activation, retention, and referral. For each experiment specify the customer segment, hypothesis, smallest useful test, primary metric, expected learning, and effort. Prioritize by impact and confidence.",
    },
]


def initialize_agent_defaults(db: Session, company_id: int):
    if db.get(models.AgentSetup, company_id):
        return
    existing_agents = db.query(models.Agent).filter_by(company_id=company_id).count()
    if existing_agents == 0:
        db.add_all(models.Agent(company_id=company_id, enabled=True, settings={}, **agent) for agent in DEFAULT_AGENTS)
    db.add(models.AgentSetup(company_id=company_id))
    db.commit()


with SessionLocal() as startup_db:
    if settings.superadmin_email and settings.superadmin_password and not startup_db.query(models.User).filter_by(email=settings.superadmin_email.lower()).first():
        org = models.Organization(name="Clops GTM")
        user = models.User(email=settings.superadmin_email.lower(), full_name="Clops GTM Superadmin", password_hash=hash_password(settings.superadmin_password), superadmin=True)
        startup_db.add_all([org, user]); startup_db.flush()
        startup_db.add(models.Membership(user_id=user.id, organization_id=org.id, role="owner"))
        startup_db.add(models.Subscription(organization_id=org.id, plan_code="free", status="active"))
        company = models.Company(name="Clops GTM", website_url="https://clopsai.com", organization_id=org.id)
        startup_db.add(company); startup_db.flush(); startup_db.commit()
        initialize_agent_defaults(startup_db, company.id)


@app.get("/health")
def health():
    return {"status": "ok", "service": "clops-gtm-api"}


def organization_openai_key(db: Session, organization_id: int | None):
    secret = db.query(models.OrganizationSecret).filter_by(organization_id=organization_id, provider="openai").order_by(models.OrganizationSecret.id.desc()).first() if organization_id else None
    if not secret:return settings.openai_api_key
    try:return encryptor().decrypt(secret.secret_ciphertext.encode()).decode()
    except InvalidToken as exc:raise HTTPException(424,"The saved OpenAI key cannot be decrypted. Remove it in Settings and save the key again.") from exc


def organization_provider_key(db:Session,organization_id:int|None,provider:str):
    row=db.query(models.OrganizationSecret).filter_by(organization_id=organization_id,provider=provider).order_by(models.OrganizationSecret.id.desc()).first() if organization_id else None
    return encryptor().decrypt(row.secret_ciphertext.encode()).decode() if row else None


class _PageText(HTMLParser):
    def __init__(self):
        super().__init__(); self.parts=[]; self.hidden=0
    def handle_starttag(self, tag, attrs):
        if tag in ("script", "style", "noscript", "svg"): self.hidden += 1
    def handle_endtag(self, tag):
        if tag in ("script", "style", "noscript", "svg") and self.hidden: self.hidden -= 1
    def handle_data(self, data):
        if not self.hidden and data.strip(): self.parts.append(data.strip())


class _NoRedirectHandler(urllib.request.HTTPRedirectHandler):
    # Redirect targets are not revalidated by urllib; rejecting redirects prevents
    # website fetches and webhook deliveries from becoming SSRF pivots.
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None


def open_without_redirects(request, timeout: int):
    return urllib.request.build_opener(_NoRedirectHandler).open(request, timeout=timeout)


def fetch_public_website(url: str):
    parsed=urllib.parse.urlparse(url)
    if parsed.scheme not in ("http","https") or not parsed.hostname or parsed.port not in (None,80,443):
        raise HTTPException(422,"Enter a public website URL using HTTP or HTTPS.")
    host=parsed.hostname
    try:
        for info in socket.getaddrinfo(host,None):
            address=ipaddress.ip_address(info[4][0])
            if not address.is_global: raise HTTPException(422,"Private and local website addresses cannot be analyzed.")
    except HTTPException:
        if 'agent_run' in locals(): agent_run.status="failed";agent_run.error="Agent execution failed before producing a result.";agent_run.completed_at=datetime.now(timezone.utc);save(db,agent_run);enqueue_webhook_event(db,company.organization_id,"agent.run.failed",{"agent_run_id":agent_run.id,"agent_id":agent.id,"company_id":company.id,"scheduled":False})
        raise
    except Exception as exc: raise HTTPException(422,"Could not resolve the public website host.") from exc
    request=urllib.request.Request(url,headers={"User-Agent":"ClopsGTMResearch/1.0 (+https://clopsai.com)","Accept":"text/html,application/xhtml+xml"})
    try:
        with open_without_redirects(request,timeout=15) as response:
            final=urllib.parse.urlparse(response.geturl())
            if final.hostname!=host: raise HTTPException(422,"The website redirected to a different host. Enter its final URL and try again.")
            raw=response.read(1_500_000)
            charset=response.headers.get_content_charset() or "utf-8"
            html=raw.decode(charset,errors="replace")
    except HTTPException: raise
    except Exception as exc: raise HTTPException(502,"The website could not be fetched. Check that it is publicly accessible and try again.") from exc
    parser=_PageText(); parser.feed(html)
    text=" ".join(parser.parts)
    if not text: raise HTTPException(422,"No readable page text was found on this website.")
    return text[:24000]


def generate_website_market_analysis(company_name: str, website_url: str, focus: str, api_key: str):
    website_text=fetch_public_website(website_url)
    from openai import OpenAI
    response=OpenAI(api_key=api_key).responses.create(model=settings.openai_model,tools=[{"type":"web_search"}],input=[
        {"role":"system","content":"You are Clops GTM's market research and launch strategist. Analyze the provided public company website. Use live web search to research the category, competitors, market signals, and buyer context. Separate evidence from hypotheses. Return concise Markdown with sections: Company and offer; Ideal customer profile; Positioning and differentiation; Competitors and market signals; Launch and growth plan; Risks and assumptions; Sources. Cite factual claims with clickable source URLs. Do not invent leads or contact details. This is research and draft planning only; never send email or claim outreach has been sent."},
        {"role":"user","content":f"Company: {company_name}\nWebsite: {website_url}\nResearch focus: {focus or 'Analyze the company, market, customer segments, competitors, and practical GTM opportunities.'}\n\nExtracted public website text:\n{website_text}"}
    ],store=False)
    analysis=response.output_text
    if not analysis: raise ValueError("OpenAI returned no analysis text.")
    sources=[]
    for item in response.output:
        if getattr(item,"type",None)!="message": continue
        for content in getattr(item,"content",[]) or []:
            for annotation in getattr(content,"annotations",[]) or []:
                if getattr(annotation,"type",None)=="url_citation":
                    source={"title":getattr(annotation,"title",None),"url":getattr(annotation,"url",None)}
                    if source["url"] and source not in sources: sources.append(source)
    return analysis,sources


def run_company_research(company: models.Company, website_url: str, focus: str, api_key: str, db: Session, agent_name: str | None = None, existing_run: models.ResearchRun | None = None):
    run=existing_run or models.ResearchRun(company_id=company.id,source_url=website_url,status="running",findings={"summary":"Analyzing the website and market…","focus":focus})
    if existing_run:
        run.status="running";run.source_url=website_url;run.findings={"summary":"Analyzing the website and market…","focus":focus}
    else: db.add(run)
    db.commit();db.refresh(run)
    try:
        analysis,sources=generate_website_market_analysis(company.name,website_url,focus,api_key)
        findings={"summary":analysis[:12000],"analysis":analysis,"sources":sources,"provider":"openai","website_url":website_url,"focus":focus}
        if agent_name: findings["agent"]=agent_name
        run.status="completed";run.findings=findings
    except HTTPException as exc:
        run.status="failed";run.findings={"summary":str(exc.detail),"error":str(exc.detail),"focus":focus,"website_url":website_url}
    except Exception:
        run.status="failed";run.findings={"summary":"OpenAI could not complete this run. Check the key, model access, and billing, then retry.","error":"OpenAI request failed.","focus":focus,"website_url":website_url}
    db.commit();db.refresh(run)
    if run.status=="completed":enqueue_webhook_event(db,company.organization_id,"research.completed",{"research_id":run.id,"company_id":company.id,"source_url":run.source_url,"findings":run.findings})
    return run


@app.post("/api/companies/{company_id}/autogtm/analyze",status_code=201)
def analyze_company_for_gtm(company_id:int,payload:dict,request:Request,db:Session=Depends(get_db)):
    company=require_company(db,company_id)
    api_key=organization_openai_key(db,company.organization_id)
    if not api_key: raise HTTPException(424,"Add your OpenAI API key in Settings to run AutoGTM analysis.")
    focus=str(payload.get("focus", ""))[:2000]
    try:
        analysis,sources=generate_website_market_analysis(company.name,company.website_url,focus,api_key)
        findings={"summary":analysis[:12000],"analysis":analysis,"sources":sources,"focus":focus,"provider":"openai","website_url":company.website_url}
        research=save(db,models.ResearchRun(company_id=company.id,source_url=company.website_url,status="completed",findings=findings))
        plan=save(db,models.GTMPlan(company_id=company.id,title=f"{company.name} AI GTM plan",status="draft",strategy={"analysis":analysis,"sources":sources,"focus":focus,"created_by":"OpenAI AutoGTM"}))
        return {"research":schemas.ResearchRead.model_validate(research),"plan":schemas.PlanRead.model_validate(plan),"analysis":analysis,"sources":sources}
    except HTTPException: raise
    except Exception as exc:
        raise HTTPException(502,"OpenAI could not complete the AutoGTM analysis. Check the API key, model access, and billing, then retry.") from exc


@app.post("/api/companies/{company_id}/pmf/analyze",status_code=201)
def analyze_product_market_fit(company_id:int,payload:dict,request:Request,db:Session=Depends(get_db)):
    company=require_company(db,company_id)
    api_key=organization_openai_key(db,company.organization_id)
    if not api_key:raise HTTPException(424,"Add your OpenAI API key in Settings before running Product Market Fit analysis.")
    mode=str(payload.get("mode","form"))
    if mode not in ("form","website"):raise HTTPException(422,"Choose form-based or website-based analysis.")
    requested_url=str(payload.get("product_url") or company.website_url).strip()[:2048]
    parsed_url=urllib.parse.urlparse(requested_url)
    if parsed_url.scheme not in ("http","https") or not parsed_url.hostname:raise HTTPException(422,"Enter a complete product website URL using HTTP or HTTPS.")
    fields={key:str(payload.get(key,"")).strip()[:3000] for key in ("product_name","idea","customer","problem","workaround","evidence","pricing","alternatives","stage","market")}
    if mode=="form" and (len(fields["idea"])<20 or len(fields["customer"])<5 or len(fields["problem"])<10):
        raise HTTPException(422,"Describe the product idea, target customer, and problem before running the assessment.")
    website_text=fetch_public_website(requested_url)
    from openai import OpenAI
    system_prompt=("You are an experienced product-market-fit researcher and product strategist. Assess the supplied startup/product hypothesis using the supplied product website and live public web research. When website analysis is requested, derive the offer, audience, use cases, and stated capabilities from the page, but label anything not explicitly supported as an inference or hypothesis and never pretend the user supplied it. Return one JSON object with keys: title, executive_summary, recommendation (validate|iterate|narrow|proceed_cautiously), confidence (low|medium|high), overall_score (integer 0-100), score_label (always explain this is a directional hypothesis, not measured PMF), problem_statement, ideal_customer_profile (object with segment, buyer, user, context, urgent_job), problem_evidence (array of objects with claim, evidence_type (observed|source|hypothesis), note, source_url), alternatives (array of objects with name, category, why_customers_choose_it, source_url), differentiation (string), dimensions (array of exactly 6 objects with name, score integer 0-100, rationale, evidence_gap), product_shaping (object with now, next, later arrays of objects with recommendation and rationale), validation_experiments (array of objects with name, hypothesis, method, success_signal, threshold, duration_days integer, cost_level (low|medium|high)), risks (array of objects with risk, likelihood, mitigation), assumptions_to_test (array of strings), sources (array of objects with title and url). Be skeptical and specific. Distinguish website statements, user claims, sourced facts, and hypotheses. Do not invent customers, interviews, revenue, conversion, market size, or product capabilities. Never claim that product-market fit is proven from desk research. If evidence is weak, lower confidence and give the next cheapest experiment. Keep the output actionable and return valid JSON only.")
    user_context={"company":company.name,"company_website":company.website_url,"product_website":requested_url,"analysis_mode":mode,"website_text":website_text,"product_hypothesis":fields if mode=="form" else {},"instruction":"Evaluate customer-problem fit, urgency, reachable segment, alternatives, willingness-to-pay evidence, differentiation, and smallest product scope. Recommend how to shape the product now/next/later and experiments that could falsify the idea. For website mode, infer the product hypothesis from this page and call out missing customer validation. Cite live web sources for external market claims."}
    try:
        client=OpenAI(api_key=api_key)
        research_response=client.responses.create(model=settings.openai_model,tools=[{"type":"web_search"}],input=[
            {"role":"system","content":"Research the product category and customer problem using live web search. Return concise plain-text notes with links/citations for market size only when credible, customer demand signals, direct and indirect alternatives, pricing, and category trends. Separate sourced facts from inference. Do not produce JSON."},
            {"role":"user","content":json.dumps(user_context,ensure_ascii=False)}
        ],store=False)
        research_notes=research_response.output_text or ""
        if not research_notes:raise ValueError("OpenAI returned no live market research notes.")
        research_sources=[]
        for item in research_response.output:
            if getattr(item,"type",None)!="message":continue
            for content in getattr(item,"content",[]) or []:
                for annotation in getattr(content,"annotations",[]) or []:
                    if getattr(annotation,"type",None)=="url_citation":
                        source={"title":getattr(annotation,"title",None) or "Web source","url":getattr(annotation,"url",None)}
                        if source["url"] and source not in research_sources:research_sources.append(source)
        structured_input={**user_context,"public_market_research":research_notes,"research_sources":research_sources}
        structured_prompt=system_prompt.replace("using the supplied product website and live public web research","using the supplied product website and public market research notes")
        response=client.responses.create(model=settings.openai_model,input=[
            {"role":"system","content":structured_prompt},
            {"role":"user","content":json.dumps(structured_input,ensure_ascii=False)}
        ],text={"format":{"type":"json_object"}},store=False)
        report=json.loads(response.output_text or "{}")
        if not isinstance(report,dict) or not report.get("executive_summary"):raise ValueError("OpenAI returned an incomplete PMF assessment.")
        report["overall_score"]=max(0,min(100,int(report.get("overall_score",0))))
        report["sources"]=report.get("sources") if isinstance(report.get("sources"),list) else []
        for item in research_response.output+response.output:
            if getattr(item,"type",None)!="message":continue
            for content in getattr(item,"content",[]) or []:
                for annotation in getattr(content,"annotations",[]) or []:
                    if getattr(annotation,"type",None)=="url_citation":
                        source={"title":getattr(annotation,"title",None) or "Web source","url":getattr(annotation,"url",None)}
                        if source["url"] and source not in report["sources"]:report["sources"].append(source)
        report["analysis_mode"]=mode;report["product_url"]=requested_url
        summary=f"{report.get('recommendation','Review')} · directional fit score {report['overall_score']}/100. {str(report['executive_summary'])[:1200]}"
        analysis=json.dumps(report,ensure_ascii=False)
        run=save(db,models.ResearchRun(company_id=company.id,source_url=requested_url,status="completed",findings={"report_type":"product_market_fit","title":report.get("title") or fields["product_name"] or "Product Market Fit assessment","summary":summary,"analysis":analysis,"structured_report":report,"product_hypothesis":fields if mode=="form" else {},"analysis_mode":mode,"product_url":requested_url,"sources":report["sources"],"provider":"openai"}))
        enqueue_webhook_event(db,company.organization_id,"research.completed",{"research_id":run.id,"company_id":company.id,"report_type":"product_market_fit","source_url":requested_url})
        return {"research":schemas.ResearchRead.model_validate(run),"report":report}
    except HTTPException:raise
    except Exception as exc:
        detail=f"Product Market Fit analysis failed ({type(exc).__name__}): {str(exc)[:320]}"
        raise HTTPException(502,detail) from exc


# Company workspace CRUD
@app.post("/api/companies", response_model=schemas.CompanyRead, status_code=201)
def create_company(payload: schemas.CompanyCreate, request: Request, db: Session = Depends(get_db)):
    company = save(db, models.Company(name=payload.name.strip(), website_url=str(payload.website_url), organization_id=request.state.organization_id))
    initialize_agent_defaults(db, company.id)
    return company


@app.get("/api/companies", response_model=list[schemas.CompanyRead])
def list_companies(request: Request, db: Session = Depends(get_db)):
    return db.query(models.Company).filter_by(organization_id=request.state.organization_id).order_by(models.Company.created_at.desc()).all()


@app.get("/api/companies/{company_id}", response_model=schemas.CompanyRead)
def get_company(company_id: int, db: Session = Depends(get_db)):
    return require_company(db, company_id)


@app.patch("/api/companies/{company_id}", response_model=schemas.CompanyRead)
def update_company(company_id: int, payload: schemas.CompanyUpdate, db: Session = Depends(get_db)):
    company = require_company(db, company_id)
    apply_patch(company, payload)
    return save(db, company)


@app.delete("/api/companies/{company_id}", status_code=204)
def delete_company(company_id: int, db: Session = Depends(get_db)):
    company = require_company(db, company_id)
    db.delete(company)
    db.commit()
    return Response(status_code=204)


# Website research CRUD. Runs can be marked completed and store editable findings.
@app.post("/api/companies/{company_id}/research", response_model=schemas.ResearchRead, status_code=201)
def start_research(company_id: int, payload: schemas.ResearchCreate, db: Session = Depends(get_db)):
    company = require_company(db, company_id)
    website_url=str(payload.website_url)
    api_key=organization_openai_key(db,company.organization_id)
    if not api_key: raise HTTPException(424,"Add your OpenAI API key in Settings to process a research run.")
    return run_company_research(company,website_url,"Market research and GTM opportunities",api_key,db)


@app.get("/api/companies/{company_id}/research", response_model=list[schemas.ResearchRead])
def list_research(company_id: int, db: Session = Depends(get_db)):
    require_company(db, company_id)
    return db.query(models.ResearchRun).filter_by(company_id=company_id).order_by(models.ResearchRun.created_at.desc()).all()


@app.get("/api/research/{run_id}", response_model=schemas.ResearchRead)
def get_research(run_id: int, db: Session = Depends(get_db)):
    return require_child(db, models.ResearchRun, run_id)


@app.post("/api/research/{run_id}/run", response_model=schemas.ResearchRead)
def retry_research(run_id:int,db:Session=Depends(get_db)):
    run=require_child(db,models.ResearchRun,run_id)
    company=require_company(db,run.company_id)
    api_key=organization_openai_key(db,company.organization_id)
    if not api_key: raise HTTPException(424,"Add an OpenAI key in Settings before running research.")
    findings=run.findings or {}
    focus=str(findings.get("focus") or "Market research and GTM opportunities")
    return run_company_research(company,run.source_url,focus,api_key,db,existing_run=run)


@app.patch("/api/research/{run_id}", response_model=schemas.ResearchRead)
def update_research(run_id: int, payload: schemas.ResearchUpdate, db: Session = Depends(get_db)):
    run = require_child(db, models.ResearchRun, run_id)
    apply_patch(run, payload)
    return save(db, run)


@app.delete("/api/research/{run_id}", status_code=204)
def delete_research(run_id: int, db: Session = Depends(get_db)):
    run = require_child(db, models.ResearchRun, run_id)
    db.delete(run)
    db.commit()
    return Response(status_code=204)


# Competitor CRUD
@app.get("/api/companies/{company_id}/competitors", response_model=list[schemas.CompetitorRead])
def list_competitors(company_id: int, db: Session = Depends(get_db)):
    require_company(db, company_id)
    return db.query(models.Competitor).filter_by(company_id=company_id).order_by(models.Competitor.created_at.desc()).all()


@app.post("/api/companies/{company_id}/competitors", response_model=schemas.CompetitorRead, status_code=201)
def add_competitor(company_id: int, payload: schemas.CompetitorCreate, db: Session = Depends(get_db)):
    company = require_company(db, company_id)
    enforce_plan_limit(db, company, "competitors", db.query(models.Competitor).filter_by(company_id=company_id).count())
    return save(db, models.Competitor(company_id=company_id, name=payload.name.strip(), website_url=str(payload.website_url)))


@app.get("/api/competitors/{competitor_id}", response_model=schemas.CompetitorRead)
def get_competitor(competitor_id: int, db: Session = Depends(get_db)):
    return require_child(db, models.Competitor, competitor_id)


@app.patch("/api/competitors/{competitor_id}", response_model=schemas.CompetitorRead)
def update_competitor(competitor_id: int, payload: schemas.CompetitorUpdate, db: Session = Depends(get_db)):
    competitor = require_child(db, models.Competitor, competitor_id)
    apply_patch(competitor, payload)
    return save(db, competitor)


@app.delete("/api/competitors/{competitor_id}", status_code=204)
def delete_competitor(competitor_id: int, db: Session = Depends(get_db)):
    competitor = require_child(db, models.Competitor, competitor_id)
    db.delete(competitor)
    db.commit()
    return Response(status_code=204)


# Signal CRUD, scoped through the parent competitor.
@app.get("/api/companies/{company_id}/signals", response_model=list[schemas.SignalRead])
def list_signals(company_id: int, db: Session = Depends(get_db)):
    require_company(db, company_id)
    return db.query(models.MarketSignal).join(models.Competitor).filter(models.Competitor.company_id == company_id).order_by(models.MarketSignal.observed_at.desc()).all()


@app.post("/api/competitors/{competitor_id}/signals", response_model=schemas.SignalRead, status_code=201)
def create_signal(competitor_id: int, payload: schemas.SignalCreate, db: Session = Depends(get_db)):
    require_child(db, models.Competitor, competitor_id)
    values = payload.model_dump()
    if values.get("source_url"):
        values["source_url"] = str(values["source_url"])
    signal = models.MarketSignal(competitor_id=competitor_id, **values)
    return save(db, signal)


@app.get("/api/signals/{signal_id}", response_model=schemas.SignalRead)
def get_signal(signal_id: int, db: Session = Depends(get_db)):
    return require_child(db, models.MarketSignal, signal_id)


@app.patch("/api/signals/{signal_id}", response_model=schemas.SignalRead)
def update_signal(signal_id: int, payload: schemas.SignalUpdate, db: Session = Depends(get_db)):
    signal = require_child(db, models.MarketSignal, signal_id)
    apply_patch(signal, payload)
    return save(db, signal)


@app.delete("/api/signals/{signal_id}", status_code=204)
def delete_signal(signal_id: int, db: Session = Depends(get_db)):
    signal = require_child(db, models.MarketSignal, signal_id)
    db.delete(signal)
    db.commit()
    return Response(status_code=204)


# Editable GTM plans
@app.get("/api/companies/{company_id}/plans", response_model=list[schemas.PlanRead])
def list_plans(company_id: int, db: Session = Depends(get_db)):
    require_company(db, company_id)
    return db.query(models.GTMPlan).filter_by(company_id=company_id).order_by(models.GTMPlan.created_at.desc()).all()


@app.post("/api/companies/{company_id}/plans", response_model=schemas.PlanRead, status_code=201)
def create_plan(company_id: int, payload: schemas.PlanCreate, db: Session = Depends(get_db)):
    require_company(db, company_id)
    plan = models.GTMPlan(company_id=company_id, **payload.model_dump())
    return save(db, plan)


@app.get("/api/plans/{plan_id}", response_model=schemas.PlanRead)
def get_plan(plan_id: int, db: Session = Depends(get_db)):
    return require_child(db, models.GTMPlan, plan_id)


@app.patch("/api/plans/{plan_id}", response_model=schemas.PlanRead)
def update_plan(plan_id: int, payload: schemas.PlanUpdate, db: Session = Depends(get_db)):
    plan = require_child(db, models.GTMPlan, plan_id)
    apply_patch(plan, payload)
    return save(db, plan)


@app.delete("/api/plans/{plan_id}", status_code=204)
def delete_plan(plan_id: int, db: Session = Depends(get_db)):
    plan = require_child(db, models.GTMPlan, plan_id)
    db.delete(plan)
    db.commit()
    return Response(status_code=204)


GTM_ARTIFACT_KINDS={"calendar","risk","budget","task","stage"}


@app.get("/api/companies/{company_id}/gtm-artifacts",response_model=list[schemas.GTMArtifactRead])
def list_gtm_artifacts(company_id:int,kind:str|None=None,db:Session=Depends(get_db)):
    require_company(db,company_id)
    if kind and kind not in GTM_ARTIFACT_KINDS: raise HTTPException(422,"Unsupported GTM execution record type.")
    query=db.query(models.GTMArtifact).filter_by(company_id=company_id)
    if kind: query=query.filter_by(kind=kind)
    return query.order_by(models.GTMArtifact.due_date.asc().nullslast(),models.GTMArtifact.created_at.desc()).all()


@app.post("/api/companies/{company_id}/gtm-artifacts",response_model=schemas.GTMArtifactRead,status_code=201)
def create_gtm_artifact(company_id:int,payload:schemas.GTMArtifactCreate,db:Session=Depends(get_db)):
    require_company(db,company_id)
    if payload.kind not in GTM_ARTIFACT_KINDS: raise HTTPException(422,"Unsupported GTM execution record type.")
    if not payload.title.strip(): raise HTTPException(422,"Add a title for this GTM execution record.")
    return save(db,models.GTMArtifact(company_id=company_id,kind=payload.kind,title=payload.title.strip(),status=payload.status,due_date=payload.due_date,data=payload.data))


@app.patch("/api/gtm-artifacts/{artifact_id}",response_model=schemas.GTMArtifactRead)
def update_gtm_artifact(artifact_id:int,payload:schemas.GTMArtifactUpdate,db:Session=Depends(get_db)):
    artifact=require_child(db,models.GTMArtifact,artifact_id)
    for key,value in payload.model_dump(exclude_unset=True).items():
        if key=="due_date": artifact.due_date=value
        elif value is not None: setattr(artifact,key,value)
    return save(db,artifact)


@app.delete("/api/gtm-artifacts/{artifact_id}",status_code=204)
def delete_gtm_artifact(artifact_id:int,db:Session=Depends(get_db)):
    artifact=require_child(db,models.GTMArtifact,artifact_id)
    db.delete(artifact);db.commit()
    return Response(status_code=204)


# AI teammate CRUD and editable configuration.
@app.get("/api/companies/{company_id}/agents", response_model=list[schemas.AgentRead])
def list_agents(company_id: int, db: Session = Depends(get_db)):
    require_company(db, company_id)
    initialize_agent_defaults(db, company_id)
    return db.query(models.Agent).filter_by(company_id=company_id).order_by(models.Agent.created_at.asc()).all()


@app.post("/api/companies/{company_id}/agents", response_model=schemas.AgentRead, status_code=201)
def create_agent(company_id: int, payload: schemas.AgentCreate, db: Session = Depends(get_db)):
    company = require_company(db, company_id)
    enforce_plan_limit(db, company, "agents", db.query(models.Agent).filter_by(company_id=company_id).count())
    return save(db, models.Agent(company_id=company_id, **payload.model_dump()))


@app.get("/api/agents/{agent_id}", response_model=schemas.AgentRead)
def get_agent(agent_id: int, db: Session = Depends(get_db)):
    return require_child(db, models.Agent, agent_id)


@app.patch("/api/agents/{agent_id}", response_model=schemas.AgentRead)
def update_agent(agent_id: int, payload: schemas.AgentUpdate, db: Session = Depends(get_db)):
    agent = require_child(db, models.Agent, agent_id)
    apply_patch(agent, payload)
    return save(db, agent)


@app.delete("/api/agents/{agent_id}", status_code=204)
def delete_agent(agent_id: int, db: Session = Depends(get_db)):
    agent = require_child(db, models.Agent, agent_id)
    db.delete(agent)
    db.commit()
    return Response(status_code=204)


def execute_ai_agent(agent: models.Agent, company: models.Company, goal: str, api_key: str, db: Session):
    website_text=fetch_public_website(company.website_url)
    competitors=db.query(models.Competitor).filter_by(company_id=company.id).all()
    signals=db.query(models.MarketSignal).join(models.Competitor).filter(models.Competitor.company_id==company.id).order_by(models.MarketSignal.observed_at.desc()).limit(30).all()
    from openai import OpenAI
    response=OpenAI(api_key=api_key).responses.create(model=settings.openai_model,tools=[{"type":"web_search"}],input=[
        {"role":"system","content":f"You are {agent.name}, a specialist GTM agent ({agent.role}). Follow these agent instructions: {agent.instructions or agent.description}. Analyze the supplied company website and use live web search for current evidence relevant to the task. Distinguish sourced facts from hypotheses. Provide a practical, structured Markdown report with recommendations and clickable source URLs. Create internal research and plan drafts only. Never send email or publish anything."},
        {"role":"user","content":f"Company: {company.name} ({company.website_url})\nTask: {goal}\nWebsite text: {website_text}\nCompetitors: {json.dumps([{'name':c.name,'website':c.website_url} for c in competitors],ensure_ascii=False)}\nSaved market signals: {json.dumps([{'competitor':s.competitor.name,'title':s.title,'summary':s.summary,'source':s.source_url} for s in signals],ensure_ascii=False)}"}
    ],store=False)
    analysis=response.output_text
    if not analysis: raise ValueError("OpenAI returned no agent result.")
    sources=[]
    for item in response.output:
        if getattr(item,"type",None)!="message": continue
        for content in getattr(item,"content",[]) or []:
            for annotation in getattr(content,"annotations",[]) or []:
                if getattr(annotation,"type",None)=="url_citation":
                    source={"title":getattr(annotation,"title",None),"url":getattr(annotation,"url",None)}
                    if source["url"] and source not in sources: sources.append(source)
    run=save(db,models.ResearchRun(company_id=company.id,source_url=company.website_url,status="completed",findings={"summary":analysis[:12000],"analysis":analysis,"sources":sources,"provider":"openai","agent":agent.name,"focus":goal,"website_url":company.website_url}))
    plan=None
    if agent.role in ("strategist","launch_planner","growth_analyst"):
        plan=save(db,models.GTMPlan(company_id=company.id,title=f"{company.name} — {agent.name} plan",status="draft",strategy={"positioning":analysis[:400],"audience":"See the full AI agent analysis for target customer details.","channels":"See the full AI agent analysis for recommended channels.","launch_goal":"Review and set a measurable outcome based on the analysis.","notes":f"AI generated by {agent.name}. Full analysis and sources are saved in Market research run #{run.id}.","analysis":analysis,"sources":sources,"research_id":run.id}))
    return run,plan


@app.post("/api/agents/{agent_id}/runs",status_code=201)
def run_agent_endpoint(agent_id:int,payload:dict,db:Session=Depends(get_db)):
    agent=require_child(db,models.Agent,agent_id)
    if not agent.enabled: raise HTTPException(409,"This AI teammate is paused.")
    company=require_company(db,agent.company_id)
    api_key=organization_openai_key(db,company.organization_id)
    if not api_key: raise HTTPException(424,"Add an OpenAI key in Settings before running an AI teammate.")
    goal=str(payload.get("goal") or agent.description or f"Run your {agent.role} analysis.")[:2000]
    try:
        agent_run=save(db,models.AgentRun(agent_id=agent.id,status="running",goal=goal,scheduled=False,started_at=datetime.now(timezone.utc)))
        run,plan=execute_ai_agent(agent,company,goal,api_key,db)
        agent_run.status="completed";agent_run.output_data={"research_id":run.id,"plan_id":plan.id if plan else None,"analysis":run.findings.get("analysis"),"sources":run.findings.get("sources",[])};agent_run.completed_at=datetime.now(timezone.utc);save(db,agent_run)
        enqueue_webhook_event(db,company.organization_id,"agent.run.completed",{"agent_run_id":agent_run.id,"agent_id":agent.id,"company_id":company.id,"research_id":run.id,"plan_id":plan.id if plan else None,"scheduled":False})
        return {"run_id":agent_run.id,"research":schemas.ResearchRead.model_validate(run),"plan":schemas.PlanRead.model_validate(plan) if plan else None,"analysis":run.findings.get("analysis"),"sources":run.findings.get("sources",[])}
    except HTTPException: raise
    except Exception as exc:
        if 'agent_run' in locals(): agent_run.status="failed";agent_run.error="Agent execution failed. Check the configured AI provider and retry.";agent_run.completed_at=datetime.now(timezone.utc);save(db,agent_run);enqueue_webhook_event(db,company.organization_id,"agent.run.failed",{"agent_run_id":agent_run.id,"agent_id":agent.id,"company_id":company.id,"scheduled":False})
        raise HTTPException(502,"OpenAI could not complete this agent run. Check the key, model access, and billing, then retry.") from exc


@app.get("/api/agents/{agent_id}/runs")
def list_agent_runs(agent_id:int,db:Session=Depends(get_db)):
    require_child(db,models.Agent,agent_id)
    return db.query(models.AgentRun).filter_by(agent_id=agent_id).order_by(models.AgentRun.created_at.desc()).limit(100).all()


def validate_webhook_url(url:str):
    parsed=urllib.parse.urlparse(url)
    if parsed.scheme!="https" or not parsed.hostname or parsed.username or parsed.password:
        raise HTTPException(422,"Webhook endpoints must use HTTPS and cannot include credentials.")
    try:
        addresses=socket.getaddrinfo(parsed.hostname,parsed.port or 443,type=socket.SOCK_STREAM)
        if not addresses: raise ValueError()
        for address in addresses:
            ip=ipaddress.ip_address(address[4][0])
            if not ip.is_global: raise HTTPException(422,"Webhook endpoint must resolve to a public IP address.")
    except HTTPException: raise
    except Exception as exc: raise HTTPException(422,"Webhook endpoint host could not be resolved.") from exc
    return url


def enqueue_webhook_event(db:Session,organization_id:int|None,event:str,payload:dict):
    if not organization_id:return
    hooks=db.query(models.WebhookSubscription).filter_by(organization_id=organization_id,enabled=True).all()
    envelope={"id":secrets.token_hex(12),"event":event,"created_at":datetime.now(timezone.utc).isoformat(),"data":payload}
    for hook in hooks:
        if event in (hook.events or []) or "*" in (hook.events or []):
            db.add(models.WebhookDelivery(subscription_id=hook.id,event=event,payload=envelope,status="pending",next_attempt_at=datetime.now(timezone.utc)))
    db.commit()


@app.get("/api/settings/webhooks")
def list_webhooks(request:Request,db:Session=Depends(get_db)):
    rows=db.query(models.WebhookSubscription).filter_by(organization_id=request.state.organization_id).all()
    return [{"id":x.id,"name":x.name,"url":x.url,"events":x.events,"enabled":x.enabled,"created_at":x.created_at} for x in rows]


@app.post("/api/settings/webhooks",status_code=201)
def create_webhook(request:Request,payload:dict,db:Session=Depends(get_db)):
    if request.state.membership_role not in ("owner","admin"):raise HTTPException(403,"Only organization admins can manage webhooks.")
    url=validate_webhook_url(str(payload.get("url", "")))
    events=payload.get("events") or ["agent.run.completed"]
    allowed={"agent.run.completed","agent.run.failed","workflow.run.completed","research.completed","prospecting.completed","email.sent","email.failed","content.publish.approved"}
    if not isinstance(events,list) or any(e not in allowed and e!="*" for e in events):raise HTTPException(422,"One or more webhook events are unsupported.")
    signing_secret=secrets.token_urlsafe(32)
    row=models.WebhookSubscription(organization_id=request.state.organization_id,name=str(payload.get("name") or "Webhook")[:120],url=url,events=events,secret=encryptor().encrypt(signing_secret.encode()).decode(),enabled=bool(payload.get("enabled",True)))
    save(db,row)
    return {"id":row.id,"name":row.name,"url":row.url,"events":row.events,"enabled":row.enabled,"secret":signing_secret,"created_at":row.created_at}


@app.delete("/api/settings/webhooks/{hook_id}",status_code=204)
def delete_webhook(hook_id:int,request:Request,db:Session=Depends(get_db)):
    if request.state.membership_role not in ("owner","admin"):raise HTTPException(403,"Only organization admins can manage webhooks.")
    row=db.query(models.WebhookSubscription).filter_by(id=hook_id,organization_id=request.state.organization_id).first()
    if not row:raise HTTPException(404,"Webhook not found.")
    db.delete(row);db.commit();return Response(status_code=204)


@app.get("/api/settings/webhook-deliveries")
def list_webhook_deliveries(request:Request,db:Session=Depends(get_db)):
    rows=db.query(models.WebhookDelivery).join(models.WebhookSubscription).filter(models.WebhookSubscription.organization_id==request.state.organization_id).order_by(models.WebhookDelivery.created_at.desc()).limit(100).all()
    return [{"id":r.id,"subscription_id":r.subscription_id,"event":r.event,"status":r.status,"response_code":r.response_code,"attempts":r.attempts,"last_error":r.last_error,"created_at":r.created_at} for r in rows]


def public_lead(row:models.GTMLead):
    return {"id":row.id,"company_id":row.company_id,"name":row.name,"title":row.title,"email":row.email,"account_name":row.account_name,"account_domain":row.account_domain,"source":row.source,"email_status":row.email_status,"suppressed":row.suppressed,"created_at":row.created_at}


@app.get("/api/companies/{company_id}/leads")
def list_leads(company_id:int,db:Session=Depends(get_db)):
    require_company(db,company_id)
    return [public_lead(x) for x in db.query(models.GTMLead).filter_by(company_id=company_id).order_by(models.GTMLead.created_at.desc()).limit(500).all()]


@app.patch("/api/leads/{lead_id}/suppression")
def suppress_lead(lead_id:int,request:Request,payload:dict,db:Session=Depends(get_db)):
    lead=db.get(models.GTMLead,lead_id);company=db.get(models.Company,lead.company_id) if lead else None
    if not lead or not company or company.organization_id!=request.state.organization_id:raise HTTPException(404,"Lead not found.")
    lead.suppressed=bool(payload.get("suppressed",True));save(db,lead)
    return public_lead(lead)


@app.post("/api/companies/{company_id}/leads/prospect")
def prospect_leads(company_id:int,payload:dict,db:Session=Depends(get_db)):
    company=require_company(db,company_id)
    api_key=organization_provider_key(db,company.organization_id,"apollo")
    if not api_key:raise HTTPException(424,"Connect an Apollo API key in Settings → Integrations before sourcing contacts.")
    titles=[str(x)[:100] for x in (payload.get("titles") or [])[:8] if str(x).strip()]
    industries=[str(x)[:100] for x in (payload.get("industries") or [])[:8] if str(x).strip()]
    locations=[str(x)[:100] for x in (payload.get("locations") or [])[:8] if str(x).strip()]
    limit=max(1,min(10,int(payload.get("limit",5))))
    if not (titles or industries or locations):raise HTTPException(422,"Add at least one title, industry, or location filter.")
    body={"person_titles":titles,"organization_industries":industries,"organization_locations":locations,"contact_email_status":["verified"],"per_page":limit,"page":1}
    try:
        req=urllib.request.Request("https://api.apollo.io/api/v1/mixed_people/api_search",data=json.dumps(body).encode(),headers={"Content-Type":"application/json","Accept":"application/json","X-Api-Key":api_key},method="POST")
        with urllib.request.urlopen(req,timeout=20) as response:people=json.loads(response.read()).get("people",[])
    except Exception as exc:raise HTTPException(502,"Apollo prospect search failed. Check the integration key and Apollo access.") from exc
    results=[]
    for person in people[:limit]:
        person_id=person.get("id")
        if not person_id:continue
        details=person
        try:
            match_req=urllib.request.Request("https://api.apollo.io/api/v1/people/match",data=json.dumps({"id":person_id,"reveal_personal_emails":False}).encode(),headers={"Content-Type":"application/json","Accept":"application/json","X-Api-Key":api_key},method="POST")
            with urllib.request.urlopen(match_req,timeout=20) as response:details=json.loads(response.read()).get("person") or person
        except Exception: details=person
        email=(details.get("email") or "").strip().lower()
        status=str(details.get("email_status") or ("verified" if person.get("has_email") else "unverified")).lower()
        if email and status not in ("verified","valid"):status="unverified"
        hunter_key=organization_provider_key(db,company.organization_id,"hunter")
        if email and hunter_key:
            try:
                query=urllib.parse.urlencode({"email":email,"api_key":hunter_key})
                with urllib.request.urlopen(f"https://api.hunter.io/v2/email-verifier?{query}",timeout=22) as response:verification=json.loads(response.read()).get("data",{})
                status="verified" if verification.get("status")=="valid" and not verification.get("disposable") else "unverified"
            except Exception:status="unverified"
        org=details.get("organization") or person.get("organization") or {}
        first=details.get("first_name") or person.get("first_name") or ""
        last=details.get("last_name") or person.get("last_name_obfuscated") or ""
        name=(first+" "+last).strip() or "Unnamed contact"
        saved=db.query(models.GTMLead).filter_by(company_id=company.id,email=email).first() if email else None
        if saved:
            saved.name=name;saved.title=details.get("title") or person.get("title") or "";saved.account_name=org.get("name") or "";saved.account_domain=(org.get("primary_domain") or "");saved.email_status=status
        else:
            saved=models.GTMLead(company_id=company.id,name=name,title=details.get("title") or person.get("title") or "",email=email or None,account_name=org.get("name") or "",account_domain=org.get("primary_domain") or "",source="apollo",provider_id=person_id,email_status=status,metadata_json={"apollo_person_id":person_id,"match_confidence":details.get("match_confidence")})
            db.add(saved)
        db.flush();results.append(saved)
    db.commit()
    for row in results:db.refresh(row)
    enqueue_webhook_event(db,company.organization_id,"prospecting.completed",{"company_id":company.id,"source":"apollo","count":len(results),"lead_ids":[r.id for r in results]})
    return {"count":len(results),"leads":[public_lead(x) for x in results],"notice":"Apollo search can use provider credits during contact enrichment. Only verified work emails can enter the email approval flow."}


@app.get("/api/settings/execution-policy")
def get_execution_policy(request:Request,db:Session=Depends(get_db)):
    row=db.get(models.ExecutionPolicy,request.state.organization_id)
    sent=db.query(models.ExecutionApproval).filter_by(organization_id=request.state.organization_id,action="email_send",status="sent").filter(models.ExecutionApproval.executed_at>=datetime.now(timezone.utc).replace(hour=0,minute=0,second=0,microsecond=0)).count()
    key=organization_provider_key(db,request.state.organization_id,"resend")
    return {"from_email":row.from_email if row else "","daily_email_limit":row.daily_email_limit if row else 100,"daily_budget_cents":row.daily_budget_cents if row else 500,"sent_today":sent,"estimated_spend_cents":sent*4,"resend_connected":bool(key),"apollo_connected":bool(organization_provider_key(db,request.state.organization_id,"apollo")),"hunter_connected":bool(organization_provider_key(db,request.state.organization_id,"hunter")),"approval_required":True}


@app.patch("/api/settings/execution-policy")
def update_execution_policy(request:Request,payload:dict,db:Session=Depends(get_db)):
    if request.state.membership_role not in ("owner","admin"):raise HTTPException(403,"Only organization admins can change execution controls.")
    from_email=str(payload.get("from_email","")).strip().lower();limit=int(payload.get("daily_email_limit",100));budget=int(payload.get("daily_budget_cents",500))
    if from_email and not re.fullmatch(r"[^@\s]+@[^@\s]+\.[^@\s]+",from_email):raise HTTPException(422,"Enter a valid sender email address.")
    if limit<1 or limit>500:raise HTTPException(422,"Daily email limit must be between 1 and 500.")
    if budget<100 or budget>100000:raise HTTPException(422,"Daily email budget must be between $1 and $1,000.")
    row=db.get(models.ExecutionPolicy,request.state.organization_id) or models.ExecutionPolicy(organization_id=request.state.organization_id)
    row.from_email=from_email;row.daily_email_limit=limit;row.daily_budget_cents=budget;save(db,row)
    return get_execution_policy(request,db)


@app.post("/api/companies/{company_id}/leads/{lead_id}/email-approval",status_code=201)
def create_email_approval(company_id:int,lead_id:int,request:Request,payload:dict,db:Session=Depends(get_db)):
    company=require_company(db,company_id);lead=db.query(models.GTMLead).filter_by(id=lead_id,company_id=company_id).first()
    if not lead:raise HTTPException(404,"Lead not found.")
    if lead.suppressed:raise HTTPException(409,"This contact is suppressed and cannot receive outreach.")
    if not lead.email or lead.email_status not in ("verified","valid"):raise HTTPException(409,"Only contacts with a verified work email can enter outreach approval.")
    subject=str(payload.get("subject","")).strip()[:240];text_body=str(payload.get("text","")).strip()[:12000]
    if not subject or not text_body:raise HTTPException(422,"Add an email subject and message.")
    row=save(db,models.ExecutionApproval(organization_id=company.organization_id,company_id=company_id,lead_id=lead_id,action="email_send",status="pending",payload={"to":lead.email,"subject":subject,"text":text_body},created_by=request.state.user.id))
    return row


@app.post("/api/companies/{company_id}/leads/{lead_id}/draft")
def draft_lead_email(company_id:int,lead_id:int,db:Session=Depends(get_db)):
    company=require_company(db,company_id);lead=db.query(models.GTMLead).filter_by(id=lead_id,company_id=company_id).first()
    if not lead:raise HTTPException(404,"Lead not found.")
    api_key=organization_openai_key(db,company.organization_id)
    if not api_key:raise HTTPException(424,"Connect an OpenAI key to draft personalized outreach.")
    from openai import OpenAI
    response=OpenAI(api_key=api_key).responses.create(model=settings.openai_model,input=[{"role":"system","content":"Write one concise, relevant B2B first-touch email. Do not invent research, personalization, prior contact, or facts. Keep it under 120 words. Return JSON with subject and text. No HTML, links, fake claims, or deceptive urgency."},{"role":"user","content":json.dumps({"sender_company":company.name,"sender_website":company.website_url,"lead_name":lead.name,"lead_title":lead.title,"account":lead.account_name,"account_domain":lead.account_domain,"instructions":"Introduce a plausible business relevance based only on the provided context; state assumptions carefully."},ensure_ascii=False)}],text={"format":{"type":"json_object"}},store=False)
    try:result=json.loads(response.output_text or "{}")
    except Exception as exc:raise HTTPException(502,"AI returned an invalid email draft. Retry the draft.") from exc
    return {"subject":str(result.get("subject", ""))[:240],"text":str(result.get("text", ""))[:12000]}


@app.post("/api/companies/{company_id}/content-approval",status_code=201)
def create_content_approval(company_id:int,request:Request,payload:dict,db:Session=Depends(get_db)):
    company=require_company(db,company_id)
    channel=str(payload.get("channel","webhook"))[:40];content=str(payload.get("content","")).strip()[:20000];title=str(payload.get("title","Approved GTM content"))[:240]
    if not content:raise HTTPException(422,"Add the content to review.")
    return save(db,models.ExecutionApproval(organization_id=company.organization_id,company_id=company_id,action="content_publish",status="pending",payload={"channel":channel,"title":title,"content":content},created_by=request.state.user.id))


@app.get("/api/executions/approvals")
def list_execution_approvals(request:Request,db:Session=Depends(get_db)):
    return db.query(models.ExecutionApproval).filter_by(organization_id=request.state.organization_id).order_by(models.ExecutionApproval.created_at.desc()).limit(200).all()


@app.post("/api/executions/approvals/{approval_id}/reject")
def reject_execution_approval(approval_id:int,request:Request,db:Session=Depends(get_db)):
    if request.state.membership_role not in ("owner","admin"):raise HTTPException(403,"Only organization admins can decide execution approvals.")
    row=db.query(models.ExecutionApproval).filter_by(id=approval_id,organization_id=request.state.organization_id,status="pending").first()
    if not row:raise HTTPException(404,"Pending approval not found.")
    row.status="rejected";row.approved_by=request.state.user.id;row.executed_at=datetime.now(timezone.utc);return save(db,row)


@app.post("/api/executions/approvals/{approval_id}/approve")
def approve_execution_approval(approval_id:int,request:Request,db:Session=Depends(get_db)):
    if request.state.membership_role not in ("owner","admin"):raise HTTPException(403,"Only organization admins can approve external actions.")
    row=db.query(models.ExecutionApproval).filter_by(id=approval_id,organization_id=request.state.organization_id,status="pending").with_for_update().first()
    if not row:raise HTTPException(404,"Pending approval not found.")
    row.approved_by=request.state.user.id
    if row.action=="content_publish":
        publisher=db.query(models.WebhookSubscription).filter_by(organization_id=row.organization_id,enabled=True).all()
        if not any("content.publish.approved" in (hook.events or []) or "*" in (hook.events or []) for hook in publisher):raise HTTPException(424,"Connect an outbound publishing webhook subscribed to content.publish.approved before approving this content.")
        row.status="queued_external";row.executed_at=datetime.now(timezone.utc);save(db,row)
        enqueue_webhook_event(db,row.organization_id,"content.publish.approved",{"approval_id":row.id,"company_id":row.company_id,**row.payload})
        return row
    if row.action!="email_send":raise HTTPException(422,"Unsupported external action.")
    lead=db.get(models.GTMLead,row.lead_id) if row.lead_id else None
    if not lead or lead.suppressed or not lead.email or lead.email_status not in ("verified","valid"):
        row.status="blocked";row.error="Lead is missing, suppressed, or no longer has a verified email.";save(db,row);raise HTTPException(409,row.error)
    policy=db.get(models.ExecutionPolicy,row.organization_id)
    if not policy or not policy.from_email:raise HTTPException(424,"Set the verified sender address in Settings → Execution controls.")
    api_key=organization_provider_key(db,row.organization_id,"resend")
    if not api_key:raise HTTPException(424,"Connect a Resend API key in Settings → Integrations.")
    db.execute(text("SELECT pg_advisory_xact_lock(742020, :organization_id)"),{"organization_id":row.organization_id})
    day_start=datetime.now(timezone.utc).replace(hour=0,minute=0,second=0,microsecond=0)
    sent=db.query(models.ExecutionApproval).filter(models.ExecutionApproval.organization_id==row.organization_id,models.ExecutionApproval.action=="email_send",models.ExecutionApproval.status.in_(("sent","sending")),models.ExecutionApproval.executed_at>=day_start).count()
    if sent>=policy.daily_email_limit:raise HTTPException(429,"The organization’s daily send limit has been reached.")
    if (sent+1)*4>policy.daily_budget_cents:raise HTTPException(429,"The estimated daily email spend would exceed the organization’s configured budget.")
    row.status="sending";row.executed_at=datetime.now(timezone.utc);save(db,row)
    mail={"from":policy.from_email,"to":[lead.email],"subject":row.payload["subject"],"text":row.payload["text"]}
    try:
        req=urllib.request.Request("https://api.resend.com/emails",data=json.dumps(mail).encode(),headers={"Authorization":f"Bearer {api_key}","Content-Type":"application/json","Idempotency-Key":f"clops-approval-{row.id}"},method="POST")
        with urllib.request.urlopen(req,timeout=20) as response:provider_result=json.loads(response.read() or b"{}")
        row.status="sent";row.provider_result=provider_result;row.executed_at=datetime.now(timezone.utc);save(db,row)
        enqueue_webhook_event(db,row.organization_id,"email.sent",{"approval_id":row.id,"lead_id":lead.id,"company_id":row.company_id,"provider_result":provider_result})
    except Exception as exc:
        row.status="failed";row.error=str(exc)[:1000];row.executed_at=datetime.now(timezone.utc);save(db,row)
        enqueue_webhook_event(db,row.organization_id,"email.failed",{"approval_id":row.id,"lead_id":lead.id,"company_id":row.company_id,"error":row.error})
        raise HTTPException(502,"Resend rejected or could not send this approved message. Review the approval record and provider configuration.") from exc
    return row


# Reusable company knowledge and brand voice context (Copy.ai-inspired Infobase).
@app.get("/api/companies/{company_id}/knowledge", response_model=list[schemas.KnowledgeRead])
def list_knowledge(company_id: int, db: Session = Depends(get_db)):
    require_company(db, company_id)
    return db.query(models.KnowledgeEntry).filter_by(company_id=company_id).order_by(models.KnowledgeEntry.updated_at.desc()).all()


@app.post("/api/companies/{company_id}/knowledge", response_model=schemas.KnowledgeRead, status_code=201)
def create_knowledge(company_id: int, payload: schemas.KnowledgeCreate, db: Session = Depends(get_db)):
    require_company(db, company_id)
    values = payload.model_dump()
    if values.get("source_url"):
        values["source_url"] = str(values["source_url"])
    return save(db, models.KnowledgeEntry(company_id=company_id, **values))


@app.get("/api/knowledge/{entry_id}", response_model=schemas.KnowledgeRead)
def get_knowledge(entry_id: int, db: Session = Depends(get_db)):
    return require_child(db, models.KnowledgeEntry, entry_id)


@app.patch("/api/knowledge/{entry_id}", response_model=schemas.KnowledgeRead)
def update_knowledge(entry_id: int, payload: schemas.KnowledgeUpdate, db: Session = Depends(get_db)):
    entry = require_child(db, models.KnowledgeEntry, entry_id)
    apply_patch(entry, payload)
    return save(db, entry)


@app.delete("/api/knowledge/{entry_id}", status_code=204)
def delete_knowledge(entry_id: int, db: Session = Depends(get_db)):
    entry = require_child(db, models.KnowledgeEntry, entry_id)
    db.delete(entry)
    db.commit()
    return Response(status_code=204)


ACTION_TYPES = {"context", "message_house", "persona", "launch_plan", "outreach", "competitor_brief", "gap_analysis", "content_kit", "custom"}


def workflow_action(action: str, instructions: str, input_data: dict, company: models.Company, entries: list[models.KnowledgeEntry], signals: list[models.MarketSignal]):
    context = {entry.category: entry.content for entry in entries}
    brief = input_data.get("brief", "")
    product = input_data.get("product", company.name)
    audience = input_data.get("audience", context.get("icp", "Ideal customer profile needs validation"))
    position = input_data.get("positioning", context.get("positioning", "Clarify your differentiated value proposition"))
    voice = context.get("brand_voice", "Clear, useful, and specific")
    if action == "context":
        return {"summary": f"{company.name} ({company.website_url}) has {len(entries)} reusable context item(s).", "context_items": [{"title": e.title, "category": e.category} for e in entries], "brief": brief}
    if action == "message_house":
        return {"headline": f"{product}: {position}", "value_proposition": position, "target_audience": audience, "proof_points": context.get("proof", "Add customer evidence or product proof to the playbook."), "supporting_messages": [f"For {audience}", "Solve a costly problem with a focused product", "Back every claim with customer or product evidence"], "brand_voice": voice}
    if action == "persona":
        return {"primary_persona": audience, "job_to_be_done": input_data.get("job_to_be_done", "Make progress on a high-priority business outcome with less effort."), "pain_points": context.get("customer_pains", "Add customer interview or review findings to ground these hypotheses."), "buying_triggers": ["A growing team or new initiative", "Current process is too slow or fragmented", "A measurable improvement is needed"], "validation_note": "Treat these as hypotheses until validated with customer evidence."}
    if action == "launch_plan":
        return {"product": product, "audience": audience, "positioning": position, "phases": [{"phase": "Pre-launch", "actions": ["Validate the message with target customers", "Prepare launch page and sales enablement", "Recruit a small group of early users"]}, {"phase": "Launch week", "actions": ["Publish the launch story", "Activate priority channels", "Capture questions and objections"]}, {"phase": "Post-launch", "actions": ["Review conversion and activation", "Follow up with interested accounts", "Update messaging from customer feedback"]}], "success_measures": ["Qualified conversations", "Activation rate", "Customer feedback"]}
    if action == "outreach":
        return {"subject": f"A better way to {product.lower()}", "touch_1": f"Hi {{first_name}},\n\nI noticed your team may be focused on {audience.lower()}. {position}. Would it be useful to compare notes on your current approach?\n\nBest,\n{{sender_name}}", "touch_2": f"Hi {{first_name}},\n\nOne thing teams tell us is that {context.get('customer_pains', 'their current workflow is more manual than it needs to be')}. I thought this might be relevant to your work at {{company}}.\n\nBest,\n{{sender_name}}", "touch_3": f"Hi {{first_name}},\n\nShould I close the loop for now? If improving {audience.lower()} is on your roadmap, I can share a short example.\n\nBest,\n{{sender_name}}", "voice_guidance": voice, "review_note": "Personalize and verify all claims before sending."}
    if action == "competitor_brief":
        return {"signals_reviewed": len(signals), "signals": [{"type": s.signal_type, "title": s.title, "summary": s.summary, "source": s.source_url} for s in signals[:20]], "recommendation": "Review these public signals against your positioning and note only verified changes."}
    if action == "gap_analysis":
        intended = context.get("positioning", "Add intended positioning to the playbook.")
        reality = context.get("customer_pains", "Add interview, review, or support evidence to the playbook.")
        proof = context.get("proof", "Add customer evidence and product proof to the playbook.")
        return {"intended_positioning": intended, "customer_reality": reality, "available_proof": proof, "gaps_to_validate": ["Do target customers describe the problem in these terms?", "Does current proof support the main value claim?", "Are the highest-priority customer pains reflected in the message?"], "note": "This is a structured review of saved context, not independent customer research."}
    if action == "content_kit":
        return {"headline": f"A clearer way for {audience}", "subheadline": position, "benefit_points": [f"Designed around {audience}", "Reduce friction in an important workflow", "Built to support measurable business outcomes"], "social_post": f"Teams working on {audience.lower()}: we're building a more focused way to make progress. {position} Learn more at {company.website_url}", "voice_guidance": voice, "review_note": "Replace generic statements with verified product features and customer proof before publishing."}
    return {"draft": brief or instructions or "Add instructions for this action.", "review_note": "Custom action saved; connect an AI or integration provider to execute custom instructions."}


@app.get("/api/companies/{company_id}/workflows", response_model=list[schemas.WorkflowRead])
def list_workflows(company_id: int, db: Session = Depends(get_db)):
    require_company(db, company_id)
    return db.query(models.GTMWorkflow).filter_by(company_id=company_id).order_by(models.GTMWorkflow.updated_at.desc()).all()


@app.post("/api/companies/{company_id}/workflows", response_model=schemas.WorkflowRead, status_code=201)
def create_workflow(company_id: int, payload: schemas.WorkflowCreate, db: Session = Depends(get_db)):
    require_company(db, company_id)
    if payload.trigger not in ("manual","daily","weekly"):raise HTTPException(422,"Workflow trigger must be manual, daily, or weekly.")
    invalid = [step.action for step in payload.steps if step.action not in ACTION_TYPES]
    if invalid:
        raise HTTPException(status_code=422, detail=f"Unsupported workflow action: {invalid[0]}")
    workflow = models.GTMWorkflow(company_id=company_id, name=payload.name.strip(), description=payload.description, trigger=payload.trigger, enabled=payload.enabled, steps=[step.model_dump() for step in payload.steps])
    workflow=save(db, workflow)
    if workflow.trigger in ("daily","weekly"):save(db,models.ScheduledWorkflow(workflow_id=workflow.id))
    return workflow


@app.get("/api/workflows/{workflow_id}", response_model=schemas.WorkflowRead)
def get_workflow(workflow_id: int, db: Session = Depends(get_db)):
    return require_child(db, models.GTMWorkflow, workflow_id)


@app.patch("/api/workflows/{workflow_id}", response_model=schemas.WorkflowRead)
def update_workflow(workflow_id: int, payload: schemas.WorkflowUpdate, db: Session = Depends(get_db)):
    workflow = require_child(db, models.GTMWorkflow, workflow_id)
    changes = payload.model_dump(exclude_unset=True)
    if changes.get("trigger") not in (None,"manual","daily","weekly"):raise HTTPException(422,"Workflow trigger must be manual, daily, or weekly.")
    if "steps" in changes and changes["steps"] is not None:
        invalid = [step["action"] for step in changes["steps"] if step["action"] not in ACTION_TYPES]
        if invalid:
            raise HTTPException(status_code=422, detail=f"Unsupported workflow action: {invalid[0]}")
    apply_patch(workflow, payload)
    if "steps" in changes and changes["steps"] is not None:
        workflow.steps = [step.model_dump() if hasattr(step, "model_dump") else step for step in changes["steps"]]
    workflow=save(db, workflow)
    cadence=db.get(models.ScheduledWorkflow,workflow.id)
    if workflow.trigger in ("daily","weekly") and not cadence:save(db,models.ScheduledWorkflow(workflow_id=workflow.id))
    elif workflow.trigger=="manual" and cadence:db.delete(cadence);db.commit()
    return workflow


@app.delete("/api/workflows/{workflow_id}", status_code=204)
def delete_workflow(workflow_id: int, db: Session = Depends(get_db)):
    workflow = require_child(db, models.GTMWorkflow, workflow_id)
    db.delete(workflow)
    db.commit()
    return Response(status_code=204)


@app.post("/api/workflows/{workflow_id}/runs", response_model=schemas.WorkflowRunRead, status_code=201)
def run_workflow(workflow_id: int, payload: schemas.WorkflowRunCreate, db: Session = Depends(get_db)):
    workflow = require_child(db, models.GTMWorkflow, workflow_id)
    if not workflow.enabled:
        raise HTTPException(status_code=409, detail="This workflow is paused")
    company = require_company(db, workflow.company_id)
    steps = [step for step in workflow.steps if step.get("enabled", True)]
    if not steps:
        raise HTTPException(status_code=422, detail="Add at least one enabled action before running this workflow")
    entries = db.query(models.KnowledgeEntry).filter_by(company_id=company.id).all()
    signals = db.query(models.MarketSignal).join(models.Competitor).filter(models.Competitor.company_id == company.id).order_by(models.MarketSignal.observed_at.desc()).all()
    outputs = []
    ai_key=organization_openai_key(db,company.organization_id)
    if ai_key:
        try:
            from openai import OpenAI
            context={"company":{"name":company.name,"website":company.website_url},"playbook":[{"title":e.title,"category":e.category,"content":e.content[:2500]} for e in entries[:20]],"competitor_signals":[{"title":s.title,"summary":s.summary,"source_url":s.source_url} for s in signals[:30]],"input":payload.input_data,"steps":[{"id":s.get("id"),"title":s.get("title"),"action":s.get("action"),"instructions":s.get("instructions")} for s in steps]}
            response=OpenAI(api_key=ai_key).responses.create(model=settings.openai_model,tools=[{"type":"web_search"}],input=[{"role":"system","content":"Execute this GTM workflow as a research and drafting agent. Use live web search when the tasks need current market facts. Return a JSON array; one object per step, in order, with step_id, title, and result. Keep each result practical and evidence-aware, cite URLs for external facts, mark hypotheses, and create only internal drafts. Never send email, publish content, or claim external actions occurred."},{"role":"user","content":json.dumps(context,ensure_ascii=False)}],store=False)
            raw_output=(response.output_text or "").strip()
            raw_output=re.sub(r"^```(?:json)?\s*|\s*```$", "", raw_output, flags=re.I)
            parsed=json.loads(raw_output)
            if isinstance(parsed,list): outputs=parsed
        except Exception:
            outputs=[]
    mode="openai" if outputs else "contextual-template"
    ai_error=None
    if ai_key and not outputs:
        ai_error="OpenAI did not return a valid workflow result. Check the key, model access, and billing, then retry."
    if not ai_key:
        for step in steps:
            outputs.append({"step_id":step.get("id"),"title":step.get("title"),"action":step.get("action"),"result":workflow_action(step.get("action","custom"),step.get("instructions",""),payload.input_data,company,entries,signals)})
    note="Generated with the organization’s OpenAI key and live search." if mode=="openai" else (ai_error or "Template output uses saved workspace context. Connect an OpenAI key for generated analysis.")
    run = models.WorkflowRun(workflow_id=workflow.id, status="failed" if ai_error else "completed", input_data=payload.input_data, output_data={"steps": outputs, "mode":mode,"note":note}, completed_at=datetime.now(timezone.utc))
    run=save(db, run)
    if run.status=="completed":enqueue_webhook_event(db,company.organization_id,"workflow.run.completed",{"workflow_run_id":run.id,"workflow_id":workflow.id,"company_id":company.id,"output_data":run.output_data})
    return run


@app.get("/api/workflows/{workflow_id}/runs", response_model=list[schemas.WorkflowRunRead])
def list_workflow_runs(workflow_id: int, db: Session = Depends(get_db)):
    require_child(db, models.GTMWorkflow, workflow_id)
    return db.query(models.WorkflowRun).filter_by(workflow_id=workflow_id).order_by(models.WorkflowRun.created_at.desc()).all()


@app.get("/api/workflow-runs/{run_id}", response_model=schemas.WorkflowRunRead)
def get_workflow_run(run_id: int, db: Session = Depends(get_db)):
    return require_child(db, models.WorkflowRun, run_id)


@app.delete("/api/workflow-runs/{run_id}", status_code=204)
def delete_workflow_run(run_id: int, db: Session = Depends(get_db)):
    run = require_child(db, models.WorkflowRun, run_id)
    db.delete(run)
    db.commit()
    return Response(status_code=204)


CHAT_TOOLS = [
    {"type": "function", "name": "run_market_research", "description": "Run an OpenAI-powered analysis of this company website and market when the user asks for research. Save the completed findings and sources.", "parameters": {"type": "object", "properties": {"focus": {"type": "string", "description": "The requested research focus."}}, "required": ["focus"], "additionalProperties": False}, "strict": True},
    {"type": "function", "name": "create_gtm_plan", "description": "Create and save an internal GTM plan draft when the user asks for a plan or launch strategy. Draft creation is approved by the user's request; never publish or send it externally.", "parameters": {"type": "object", "properties": {"title": {"type": "string"}, "positioning": {"type": "string"}, "audience": {"type": "string"}, "channels": {"type": "string"}, "launch_goal": {"type": "string"}, "notes": {"type": "string"}}, "required": ["title", "positioning", "audience", "channels", "launch_goal", "notes"], "additionalProperties": False}, "strict": True},
    {"type": "function", "name": "run_agent", "description": "Run an enabled GTM agent with OpenAI and live web search for an explicitly requested task. Save its analysis and, for strategy agents, an editable plan draft. No external messages are sent.", "parameters": {"type": "object", "properties": {"agent_id": {"type": "integer"}, "goal": {"type": "string"}}, "required": ["agent_id", "goal"], "additionalProperties": False}, "strict": True},
    {"type": "function", "name": "run_gtm_workflow", "description": "Run an enabled saved GTM workflow when the user asks to run it by name or asks for the workflow's outcome. This creates saved internal drafts only.", "parameters": {"type": "object", "properties": {"workflow_id": {"type": "integer"}, "brief": {"type": "string"}}, "required": ["workflow_id", "brief"], "additionalProperties": False}, "strict": True},
]


def execute_chat_tool(name: str, args: dict, company: models.Company, db: Session, api_key: str | None = None):
    if name == "run_market_research":
        if not api_key: return {"error":"Connect an OpenAI key in Settings before running market research."}
        run=run_company_research(company,company.website_url,args["focus"],api_key,db)
        return {"action":"research_completed" if run.status=="completed" else "research_failed","research_id":run.id,"website":company.website_url,"focus":args["focus"],"error":run.findings.get("error")}
    if name == "create_gtm_plan":
        strategy = {key: args[key] for key in ("positioning", "audience", "channels", "launch_goal", "notes")}
        plan = save(db, models.GTMPlan(company_id=company.id, title=args["title"], status="draft", strategy=strategy))
        return {"action": "plan_created", "plan_id": plan.id, "title": plan.title, "status": plan.status}
    if name == "run_agent":
        agent = require_child(db, models.Agent, int(args["agent_id"]), company.id)
        if not agent.enabled: return {"error": f"{agent.name} is paused. Enable the agent before running it."}
        if not api_key: return {"error":"Connect an OpenAI key in Settings before running an AI teammate."}
        run,plan=execute_ai_agent(agent,company,args["goal"],api_key,db)
        return {"action":"agent_completed","agent":agent.name,"research_id":run.id,"plan_id":plan.id if plan else None}
    if name == "run_gtm_workflow":
        workflow = require_child(db, models.GTMWorkflow, int(args["workflow_id"]), company.id)
        run = run_workflow(workflow.id, schemas.WorkflowRunCreate(input_data={"brief": args["brief"], "product": company.name}), db)
        return {"action": "workflow_run_completed", "workflow": workflow.name, "run_id": run.id, "status": run.status}
    return {"error": "Unsupported action"}

def fallback_chat(message: str, company: models.Company, db: Session):
    lowered = message.lower()
    agents = db.query(models.Agent).filter_by(company_id=company.id, enabled=True).all()
    if re.search(r"\b(run|start|do|perform|create)\b.*\b(research|market analysis|market scan|website analysis)\b|\b(research|analy[sz]e|investigate)\b.*\b(market|website|company)\b", lowered):
        return (
            "### API key needed for live research\n"
            "- Open **Settings** and connect your AI key to run market research from chat.\n"
            "- Once connected, ask again to analyze your market or website.",
            {"action": "openai_key_required"},
        )
    if re.search(r"\b(create|build|draft|make|generate|write)\b.*\b(plan|launch|go.to.market|gtm|positioning)\b", lowered):
        draft_title = f"{company.name} GTM draft"
        result = execute_chat_tool("create_gtm_plan", {"title": draft_title, "positioning": "Clarify the differentiated value proposition.", "audience": "Define the ideal customer profile and buying context.", "channels": "Prioritize customer discovery and the channels your team can support.", "launch_goal": "Set a measurable customer, adoption, or pipeline goal.", "notes": f"Requested in AI Chat: {message}. Review these starting assumptions before using the plan."}, company, db)
        return (
            f"I created an editable GTM plan draft for **{company.name}**.\n\n"
            "### Draft summary\n"
            f"- **Plan:** {draft_title}\n"
            "- **Status:** Draft saved to GTM strategy\n\n"
            "### Next step\n"
            "- Review the positioning, audience, channels, and launch goal in GTM strategy before publishing.",
            result,
        )
    entries = db.query(models.KnowledgeEntry).filter_by(company_id=company.id).all()
    workflows = db.query(models.GTMWorkflow).filter_by(company_id=company.id, enabled=True).all()
    agent_names = ", ".join(agent.name for agent in agents) or "No enabled agents"
    context_items = "\n".join(f"  - **{entry.title}:** {entry.content[:180]}" for entry in entries[:4]) or "  - Playbook is empty"
    workflow_names = ", ".join(workflow.name for workflow in workflows[:4]) or "No workflows saved yet"
    answer = (
        f"Connected to **{company.name}** ({company.website_url}).\n\n"
        "### Workspace snapshot\n"
        f"- **Enabled agents:** {agent_names}\n"
        f"- **Workflows:** {workflow_names}\n"
        f"- **Saved context:**\n{context_items}\n\n"
        "### Next step\n"
        "> Add an OpenAI API key in Settings for open-ended AI answers, or ask me directly to create a starter GTM plan draft."
    )
    return answer, {"action": "workspace_help", "provider_configured": False}


@app.get("/api/ai/status")
def ai_status(request: Request, db: Session = Depends(get_db)):
    org_id = getattr(request.state, "organization_id", None)
    api_key=organization_openai_key(db,org_id)
    return {"configured": bool(api_key), "model": settings.openai_model if api_key else None}


@app.post("/api/ai/verify")
def verify_ai_key(request: Request, db: Session = Depends(get_db)):
    org_id=getattr(request.state,"organization_id",None)
    api_key=organization_openai_key(db,org_id)
    if not api_key: raise HTTPException(424,"Save an OpenAI API key in Settings first.")
    try:
        from openai import OpenAI
        OpenAI(api_key=api_key).responses.create(model=settings.openai_model,input="Reply with OK.",store=False)
        return {"valid":True,"model":settings.openai_model}
    except Exception as exc:
        detail=f"OpenAI verification failed ({type(exc).__name__}): {str(exc)[:320]}"
        raise HTTPException(502,detail) from exc


@app.get("/api/companies/{company_id}/chat", response_model=list[schemas.ChatMessageRead])
def list_chat_messages(company_id: int, db: Session = Depends(get_db)):
    require_company(db, company_id)
    return db.query(models.ChatMessage).filter_by(company_id=company_id).order_by(models.ChatMessage.created_at.asc(), models.ChatMessage.id.asc()).limit(100).all()


@app.delete("/api/companies/{company_id}/chat", status_code=204)
def clear_chat(company_id: int, db: Session = Depends(get_db)):
    require_company(db, company_id)
    db.query(models.ChatMessage).filter_by(company_id=company_id).delete(synchronize_session=False)
    db.commit()
    return Response(status_code=204)


@app.post("/api/companies/{company_id}/chat", response_model=dict)
def send_chat_message(company_id: int, payload: schemas.ChatRequest, db: Session = Depends(get_db)):
    company = require_company(db, company_id)
    message = payload.message.strip()
    if not message:
        raise HTTPException(status_code=422, detail="Message cannot be empty")
    if len(message) > 8000:
        raise HTTPException(status_code=413, detail="Message is too long")
    user_message = save(db, models.ChatMessage(company_id=company.id, role="user", content=message))
    organization_api_key = organization_openai_key(db,company.organization_id)
    if not organization_api_key:
        answer, action = fallback_chat(message, company, db)
    else:
        try:
            from openai import OpenAI
            knowledge = db.query(models.KnowledgeEntry).filter_by(company_id=company.id).all()
            agents = db.query(models.Agent).filter_by(company_id=company.id).all()
            plans = db.query(models.GTMPlan).filter_by(company_id=company.id).order_by(models.GTMPlan.created_at.desc()).limit(10).all()
            workflows = db.query(models.GTMWorkflow).filter_by(company_id=company.id, enabled=True).all()
            context = {
                "company": {"name": company.name, "website": company.website_url},
                "knowledge": [{"title": item.title, "category": item.category, "content": item.content[:3000]} for item in knowledge[:30]],
                "agents": [{"id": item.id, "name": item.name, "role": item.role, "enabled": item.enabled, "instructions": item.instructions[:1200]} for item in agents],
                "plans": [{"id": item.id, "title": item.title, "status": item.status, "strategy": item.strategy} for item in plans],
                "workflows": [{"id": item.id, "name": item.name, "description": item.description, "enabled": item.enabled} for item in workflows],
            }
            instructions = ("You are the GTM copilot inside this company's workspace. Answer questions using the supplied workspace context; distinguish known facts from assumptions and say when evidence is missing. "
                "When the user explicitly asks you to perform a task, use the relevant function tool to create a saved internal draft, queue a research record, run an enabled workflow, or review saved competitor signals. Do not ask for confirmation before these internal draft actions because the user has asked you to act. Never send or publish external messages, purchase anything, or claim that queued research has been crawled. "
                "Structure every reply cleanly in Markdown for mobile and web readability: start with a concise 1-2 sentence direct answer or task confirmation, use clear ### section headings with short bullet or numbered lists when covering multiple points or recommendations, and end task executions with a brief Next steps section explaining what was saved. Workspace context: " + json.dumps(context, ensure_ascii=False))
            history = db.query(models.ChatMessage).filter_by(company_id=company.id).order_by(models.ChatMessage.id.desc()).limit(21).all()
            history.reverse()
            input_items = [{"role": item.role, "content": item.content} for item in history]
            client = OpenAI(api_key=organization_api_key)
            response = client.responses.create(model=settings.openai_model, instructions=instructions, input=input_items, tools=CHAT_TOOLS, store=False)
            action_results = []
            for _ in range(3):
                function_calls = [item for item in response.output if getattr(item, "type", None) == "function_call"]
                if not function_calls:
                    break
                response_items = [item.model_dump() if hasattr(item, "model_dump") else item for item in response.output]
                tool_outputs = []
                for call in function_calls:
                    args = json.loads(call.arguments or "{}")
                    result = execute_chat_tool(call.name, args, company, db, organization_api_key)
                    action_results.append({"name": call.name, "result": result})
                    tool_outputs.append({"type": "function_call_output", "call_id": call.call_id, "output": json.dumps(result, ensure_ascii=False)})
                input_items.extend(response_items)
                input_items.extend(tool_outputs)
                response = client.responses.create(model=settings.openai_model, instructions=instructions, input=input_items, tools=CHAT_TOOLS, store=False)
            answer = response.output_text or "I finished the requested workspace action. You can review it in the relevant section."
            action = {"actions": action_results, "provider": "openai", "model": settings.openai_model} if action_results else {"provider": "openai", "model": settings.openai_model}
        except Exception:
            answer, action = fallback_chat(message, company, db)
            answer = "> OpenAI is configured, but the request failed. Check the key, model access, and billing. Showing workspace-only fallback guidance.\n\n" + answer
            action["provider_error_fallback"] = True
    assistant_message = save(db, models.ChatMessage(company_id=company.id, role="assistant", content=answer, action=action))
    return {"user": schemas.ChatMessageRead.model_validate(user_message), "assistant": schemas.ChatMessageRead.model_validate(assistant_message), "provider_configured": bool(organization_api_key)}


def deliver_pending_webhook(db:Session):
    delivery=db.query(models.WebhookDelivery).filter(models.WebhookDelivery.status.in_(("pending","retrying")),models.WebhookDelivery.next_attempt_at<=datetime.now(timezone.utc)).order_by(models.WebhookDelivery.created_at.asc()).with_for_update(skip_locked=True).first()
    if not delivery:return False
    hook=db.get(models.WebhookSubscription,delivery.subscription_id)
    if not hook or not hook.enabled:
        delivery.status="cancelled";db.commit();return True
    try:
        validate_webhook_url(hook.url)
        body=json.dumps(delivery.payload,separators=(",",":"),ensure_ascii=False).encode()
        try:signing_secret=encryptor().decrypt(hook.secret.encode()).decode()
        except Exception:signing_secret=hook.secret
        signature=hmac.new(signing_secret.encode(),body,hashlib.sha256).hexdigest()
        request=urllib.request.Request(hook.url,data=body,headers={"Content-Type":"application/json","X-Clops-Event":delivery.event,"X-Clops-Signature-256":f"sha256={signature}","User-Agent":"ClopsGTM-Webhooks/1.0"},method="POST")
        with open_without_redirects(request,timeout=8) as response: delivery.response_code=response.status
        delivery.status="delivered";delivery.last_error=None
    except Exception as exc:
        delivery.attempts+=1;delivery.last_error=str(exc)[:1000]
        delivery.status="failed" if delivery.attempts>=6 else "retrying"
        delivery.next_attempt_at=datetime.now(timezone.utc)+__import__("datetime").timedelta(seconds=min(3600,30*(2**delivery.attempts)))
    db.commit();return True


def scheduled_agent_tick(db:Session):
    now=datetime.now(timezone.utc)
    due=db.query(models.Agent).filter(models.Agent.enabled.is_(True),models.Agent.schedule.in_(("daily","weekly"))).order_by(models.Agent.id.asc()).all()
    for agent in due:
        interval=7 if agent.schedule=="weekly" else 1
        last=agent.last_scheduled_at
        if last and (now-last).total_seconds()<interval*86400:continue
        company=db.get(models.Company,agent.company_id)
        if not company:continue
        goal=f"Scheduled {agent.schedule} GTM check-in: {agent.description or agent.role}. Review the latest website and public market evidence, note changes since prior work where possible, and recommend the next actions."
        agent.last_scheduled_at=now;db.commit()
        run=save(db,models.AgentRun(agent_id=agent.id,status="running",goal=goal,scheduled=True,started_at=now))
        try:
            key=organization_openai_key(db,company.organization_id)
            if not key:raise ValueError("No OpenAI key configured for this organization.")
            research,plan=execute_ai_agent(agent,company,goal,key,db)
            run.status="completed";run.output_data={"research_id":research.id,"plan_id":plan.id if plan else None,"analysis":research.findings.get("analysis"),"sources":research.findings.get("sources",[])};run.completed_at=datetime.now(timezone.utc);save(db,run)
            enqueue_webhook_event(db,company.organization_id,"agent.run.completed",{"agent_run_id":run.id,"agent_id":agent.id,"company_id":company.id,"research_id":research.id,"plan_id":plan.id if plan else None,"scheduled":True})
        except Exception as exc:
            run.status="failed";run.error=str(exc)[:1000];run.completed_at=datetime.now(timezone.utc);save(db,run)
            enqueue_webhook_event(db,company.organization_id,"agent.run.failed",{"agent_run_id":run.id,"agent_id":agent.id,"company_id":company.id,"scheduled":True,"error":run.error})
        return True
    return False


def scheduled_workflow_tick(db:Session):
    now=datetime.now(timezone.utc)
    due=db.query(models.GTMWorkflow).filter(models.GTMWorkflow.enabled.is_(True),models.GTMWorkflow.trigger.in_(("daily","weekly"))).order_by(models.GTMWorkflow.id.asc()).all()
    for workflow in due:
        cadence=db.get(models.ScheduledWorkflow,workflow.id)
        if not cadence:
            cadence=models.ScheduledWorkflow(workflow_id=workflow.id,last_scheduled_at=None);db.add(cadence);db.commit()
        interval=7 if workflow.trigger=="weekly" else 1
        if cadence.last_scheduled_at and (now-cadence.last_scheduled_at).total_seconds()<interval*86400:continue
        cadence.last_scheduled_at=now;db.commit()
        try:
            run_workflow(workflow.id,schemas.WorkflowRunCreate(input_data={"brief":f"Scheduled {workflow.trigger} execution","product":db.get(models.Company,workflow.company_id).name}),db)
        except Exception as exc:
            db.add(models.WorkflowRun(workflow_id=workflow.id,status="failed",input_data={"trigger":"schedule"},output_data={"note":"Scheduled workflow execution failed.","error":str(exc)[:1000]},completed_at=datetime.now(timezone.utc)));db.commit()
        return True
    return False


def autonomy_worker():
    while True:
        db=SessionLocal()
        try:
            locked=db.execute(text("SELECT pg_try_advisory_lock(742019)" )).scalar()
            if locked:
                try:
                    if not scheduled_agent_tick(db) and not scheduled_workflow_tick(db):deliver_pending_webhook(db)
                finally:db.execute(text("SELECT pg_advisory_unlock(742019)"));db.commit()
        except Exception:
            db.rollback()
        finally:db.close()
        time.sleep(30)


@app.on_event("startup")
def start_autonomy_worker():
    threading.Thread(target=autonomy_worker,name="clops-autonomy-worker",daemon=True).start()
