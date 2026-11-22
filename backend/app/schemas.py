from datetime import datetime
from pydantic import BaseModel, ConfigDict, HttpUrl


class CompanyCreate(BaseModel):
    name: str
    website_url: HttpUrl


class CompanyUpdate(BaseModel):
    name: str | None = None
    website_url: HttpUrl | None = None


class CompanyRead(BaseModel):
    id: int
    name: str
    website_url: str
    created_at: datetime
    model_config = ConfigDict(from_attributes=True)


class ResearchCreate(BaseModel):
    website_url: HttpUrl


class ResearchRead(BaseModel):
    id: int
    company_id: int
    status: str
    source_url: str
    findings: dict | None
    created_at: datetime
    model_config = ConfigDict(from_attributes=True)


class CompetitorCreate(BaseModel):
    name: str
    website_url: HttpUrl


class CompetitorUpdate(BaseModel):
    name: str | None = None
    website_url: HttpUrl | None = None


class CompetitorRead(BaseModel):
    id: int
    company_id: int
    name: str
    website_url: str
    created_at: datetime
    model_config = ConfigDict(from_attributes=True)


class ResearchUpdate(BaseModel):
    status: str | None = None
    findings: dict | None = None


class PlanCreate(BaseModel):
    title: str = "Go-to-market plan"
    status: str = "draft"
    strategy: dict | None = None


class PlanUpdate(BaseModel):
    title: str | None = None
    status: str | None = None
    strategy: dict | None = None


class PlanRead(BaseModel):
    id: int
    company_id: int
    title: str
    status: str
    strategy: dict | None
    created_at: datetime
    model_config = ConfigDict(from_attributes=True)


class GTMArtifactCreate(BaseModel):
    kind: str
    title: str
    status: str = "planned"
    due_date: str | None = None
    data: dict = {}


class GTMArtifactUpdate(BaseModel):
    title: str | None = None
    status: str | None = None
    due_date: str | None = None
    data: dict | None = None


class GTMArtifactRead(BaseModel):
    id: int
    company_id: int
    kind: str
    title: str
    status: str
    due_date: str | None
    data: dict
    created_at: datetime
    updated_at: datetime
    model_config = ConfigDict(from_attributes=True)


class AgentCreate(BaseModel):
    name: str
    role: str = "custom"
    description: str = ""
    instructions: str = ""
    enabled: bool = True
    schedule: str = "manual"
    settings: dict | None = None


class AgentUpdate(BaseModel):
    name: str | None = None
    role: str | None = None
    description: str | None = None
    instructions: str | None = None
    enabled: bool | None = None
    schedule: str | None = None
    settings: dict | None = None


class AgentRead(BaseModel):
    id: int
    company_id: int
    name: str
    role: str
    description: str
    instructions: str
    enabled: bool
    schedule: str
    settings: dict | None
    created_at: datetime
    model_config = ConfigDict(from_attributes=True)


class SignalCreate(BaseModel):
    signal_type: str
    title: str
    summary: str
    source_url: HttpUrl | None = None


class SignalUpdate(BaseModel):
    signal_type: str | None = None
    title: str | None = None
    summary: str | None = None
    source_url: HttpUrl | None = None


class SignalRead(BaseModel):
    id: int
    competitor_id: int
    signal_type: str
    title: str
    summary: str
    source_url: str | None
    observed_at: datetime
    model_config = ConfigDict(from_attributes=True)


class KnowledgeCreate(BaseModel):
    title: str
    category: str = "company"
    content: str
    tags: list[str] = []
    source_url: HttpUrl | None = None


class KnowledgeUpdate(BaseModel):
    title: str | None = None
    category: str | None = None
    content: str | None = None
    tags: list[str] | None = None
    source_url: HttpUrl | None = None


class KnowledgeRead(BaseModel):
    id: int
    company_id: int
    title: str
    category: str
    content: str
    tags: list[str] | None
    source_url: str | None
    created_at: datetime
    updated_at: datetime
    model_config = ConfigDict(from_attributes=True)


class WorkflowStep(BaseModel):
    id: str
    action: str
    title: str
    instructions: str = ""
    enabled: bool = True


class WorkflowCreate(BaseModel):
    name: str
    description: str = ""
    trigger: str = "manual"
    enabled: bool = True
    steps: list[WorkflowStep] = []


class WorkflowUpdate(BaseModel):
    name: str | None = None
    description: str | None = None
    trigger: str | None = None
    enabled: bool | None = None
    steps: list[WorkflowStep] | None = None


class WorkflowRead(BaseModel):
    id: int
    company_id: int
    name: str
    description: str
    trigger: str
    enabled: bool
    steps: list[dict]
    created_at: datetime
    updated_at: datetime
    model_config = ConfigDict(from_attributes=True)


class WorkflowRunCreate(BaseModel):
    input_data: dict = {}


class WorkflowRunRead(BaseModel):
    id: int
    workflow_id: int
    status: str
    input_data: dict | None
    output_data: dict | None
    created_at: datetime
    completed_at: datetime | None
    model_config = ConfigDict(from_attributes=True)


class ChatRequest(BaseModel):
    message: str


class ChatMessageRead(BaseModel):
    id: int
    company_id: int
    role: str
    content: str
    action: dict | None
    created_at: datetime
    model_config = ConfigDict(from_attributes=True)
