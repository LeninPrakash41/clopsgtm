class Workflow {
  const Workflow({
    required this.id,
    required this.companyId,
    required this.name,
    required this.description,
    required this.trigger,
    required this.enabled,
  });

  final int id;
  final int companyId;
  final String name;
  final String description;
  final String trigger;
  final bool enabled;

  factory Workflow.fromJson(Map<String, dynamic> json) => Workflow(
    id: (json['id'] as num).toInt(),
    companyId: (json['company_id'] as num?)?.toInt() ?? 0,
    name: json['name']?.toString() ?? 'GTM workflow',
    description: json['description']?.toString() ?? 'A repeatable GTM playbook',
    trigger: json['trigger']?.toString() ?? 'manual',
    enabled: json['enabled'] == true,
  );
}

class WorkflowStepOutput {
  const WorkflowStepOutput({required this.title, required this.value});

  final String title;
  final dynamic value;

  factory WorkflowStepOutput.fromRaw(dynamic raw) {
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      return WorkflowStepOutput(
        title:
            map['title']?.toString() ??
            map['action']?.toString() ??
            'Workflow result',
        value: map['result'] ?? map,
      );
    }
    return WorkflowStepOutput(title: 'Workflow result', value: raw);
  }
}

class WorkflowRun {
  const WorkflowRun({
    required this.id,
    required this.workflowId,
    required this.status,
    this.outputData,
    this.createdAt,
  });

  final int id;
  final int workflowId;
  final String status;
  final Map<String, dynamic>? outputData;
  final String? createdAt;

  String? get note => outputData?['note']?.toString();

  List<WorkflowStepOutput> get steps {
    final rawSteps = outputData?['steps'];
    if (rawSteps is! List) return const [];
    return rawSteps.map(WorkflowStepOutput.fromRaw).toList(growable: false);
  }

  factory WorkflowRun.fromJson(Map<String, dynamic> json) => WorkflowRun(
    id: (json['id'] as num).toInt(),
    workflowId: (json['workflow_id'] as num?)?.toInt() ?? 0,
    status: json['status']?.toString() ?? 'completed',
    outputData: json['output_data'] is Map
        ? Map<String, dynamic>.from(json['output_data'] as Map)
        : null,
    createdAt: json['created_at']?.toString(),
  );
}
