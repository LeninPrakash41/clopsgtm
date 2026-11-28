enum HelpActionTarget { overview, research, workflows, settings }

class HelpTopic {
  const HelpTopic({
    required this.title,
    required this.category,
    required this.description,
    required this.steps,
    required this.target,
    required this.actionLabel,
  });

  final String title;
  final String category;
  final String description;
  final List<String> steps;
  final HelpActionTarget target;
  final String actionLabel;

  bool matches(String query) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return true;
    final corpus = '$title $category $description ${steps.join(' ')}'
        .toLowerCase();
    return corpus.contains(normalized);
  }
}

const List<HelpTopic> clopsHelpTopics = [
  HelpTopic(
    title: 'Get your first GTM result',
    category: 'Getting started',
    description:
        'Set up a company workspace and run your first website-based market analysis.',
    steps: [
      'Create the workspace with your company name and public website.',
      'Open Settings and save an OpenAI API key.',
      'Choose AutoGTM or Analyze my website to generate market research and a draft GTM plan.',
      'Review the saved report under Market research and refine it with GTM Copilot.',
    ],
    target: HelpActionTarget.research,
    actionLabel: 'Open Market research',
  ),
  HelpTopic(
    title: 'Validate product-market fit',
    category: 'Strategy',
    description:
        'Assess an idea, find a focused customer segment, and plan evidence-based validation experiments.',
    steps: [
      'Open Product Market Fit Analyser on web and describe the product, target customer, and painful problem.',
      'Add current workarounds, evidence, pricing signals, alternatives, and target market.',
      'Run the assessment using your company website and OpenAI web research.',
      'Review the directional score, evidence gaps, and validation experiments in Market research.',
    ],
    target: HelpActionTarget.research,
    actionLabel: 'Open Market research',
  ),
  HelpTopic(
    title: 'Use and schedule AI teammates',
    category: 'AI & agents',
    description:
        'Specialist agents research, plan, monitor, and recommend GTM actions.',
    steps: [
      'Edit agent instructions and cadence from the agent list in the web sidebar.',
      'Manual runs start when you select Run. Daily and weekly schedules run automatically.',
      'Scheduled runs use your organization’s OpenAI key and appear in Market research.',
      'Pause an agent to stop future scheduled runs.',
    ],
    target: HelpActionTarget.overview,
    actionLabel: 'Open Overview',
  ),
  HelpTopic(
    title: 'Build scheduled workflows',
    category: 'Workflows',
    description:
        'Turn repeatable GTM tasks into daily, weekly, or manual workflows.',
    steps: [
      'Open Workflows and start from a template or build an action chain on web.',
      'Set cadence to Manual, Daily, or Weekly and enable the workflow.',
      'Run enabled workflows directly from mobile and review every step output.',
      'Workflow drafts never send messages or publish content by themselves.',
    ],
    target: HelpActionTarget.workflows,
    actionLabel: 'Open Workflows',
  ),
  HelpTopic(
    title: 'Find and qualify prospects',
    category: 'Prospecting',
    description:
        'Use Apollo to discover buyer profiles and optionally Hunter to check email deliverability.',
    steps: [
      'Save Apollo and optional Hunter credentials under Settings → API keys.',
      'Open Prospecting, add role, industry, and location filters, then search.',
      'Search and enrichment can use provider credits; each search is capped at 10 contacts.',
      'Only verified work emails can enter the outreach approval flow.',
    ],
    target: HelpActionTarget.settings,
    actionLabel: 'Open Settings',
  ),
  HelpTopic(
    title: 'Review and send outreach',
    category: 'Approvals',
    description:
        'Emails are editable drafts and require an organization admin’s approval before sending.',
    steps: [
      'Connect a Resend API key and set your verified sender address in Settings.',
      'Set the daily email count and estimated spend limits in Execution controls.',
      'Draft a message from a sourced prospect, edit it, then request approval.',
      'An admin reviews the recipient and copy in Approvals before it sends.',
    ],
    target: HelpActionTarget.settings,
    actionLabel: 'Open Settings',
  ),
  HelpTopic(
    title: 'Approve content for publishing',
    category: 'Approvals',
    description:
        'Approved content is handed to a connected external publisher through webhooks.',
    steps: [
      'Create an HTTPS webhook subscribed to content.publish.approved.',
      'Send workflow output or campaign copy to the Approvals queue.',
      'An organization admin approves or rejects the content.',
      'Approved content is delivered to your publisher automation; the webhook receiver handles posting.',
    ],
    target: HelpActionTarget.workflows,
    actionLabel: 'Open Workflows',
  ),
  HelpTopic(
    title: 'Connect outbound webhooks',
    category: 'Integrations',
    description:
        'Deliver research, workflow, prospecting, and execution events to external systems.',
    steps: [
      'Add a public HTTPS endpoint in Settings → Outbound webhooks on web.',
      'Save the signing secret securely and validate X-Clops-Signature-256.',
      'Delivery attempts and response codes appear under recent deliveries.',
      'Failed requests retry with backoff, up to six attempts.',
    ],
    target: HelpActionTarget.settings,
    actionLabel: 'Open Settings',
  ),
  HelpTopic(
    title: 'Understand usage and billing',
    category: 'Billing',
    description:
        'Provider usage and Clops plan billing are separate controls.',
    steps: [
      'Open Billing on web to view your Clops plan and transactions.',
      'Apollo and Hunter may charge provider credits for search, enrichment, or verification.',
      'The email budget guardrail tracks estimated send cost without charging your card.',
      'Resend bills the account that owns the Resend API key.',
    ],
    target: HelpActionTarget.settings,
    actionLabel: 'Open Settings',
  ),
  HelpTopic(
    title: 'Troubleshoot a run',
    category: 'Troubleshooting',
    description:
        'Check the relevant integration and run history when an action fails.',
    steps: [
      'Research and scheduled agent runs need a working OpenAI key and model access.',
      'Apollo prospecting requires an eligible Apollo key; provider access and credit rules apply.',
      'Resend needs a valid API key and a sender address on a verified domain.',
      'Webhook endpoints must be reachable over HTTPS and return a successful response.',
    ],
    target: HelpActionTarget.settings,
    actionLabel: 'Open Settings',
  ),
];
