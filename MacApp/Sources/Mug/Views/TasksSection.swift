import SwiftUI
import MugKit

struct TasksSection: View {
    @Environment(AppStore.self) private var store
    @State private var newTitle = ""

    private var doneCount: Int { store.summary.tasks.filter(\.isDone).count }
    private var total: Int { store.summary.tasks.count }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Tarefas", systemImage: "checklist") {
                if total > 0 {
                    Text("\(doneCount)/\(total)")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                }
            }

            if total > 0 {
                ProgressView(value: Double(doneCount), total: Double(total))
                    .tint(.mugTeal)
                    .controlSize(.small)
            }

            if store.summary.tasks.isEmpty {
                emptyState
            } else {
                VStack(spacing: 2) {
                    ForEach(store.summary.tasks) { task in
                        TaskRow(task: task)
                    }
                }
            }

            HStack(spacing: 6) {
                Image(systemName: "plus.circle.fill").foregroundStyle(.secondary)
                TextField("Nova tarefa…", text: $newTitle)
                    .textFieldStyle(.plain)
                    .onSubmit {
                        store.addTask(title: newTitle)
                        newTitle = ""
                    }
            }
            .padding(.horizontal, 10).padding(.vertical, 8)
            .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 8))
            .padding(.top, 2)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(nsImage: MugIcon.image(level: 0, steam: false))
                .resizable()
                .frame(width: 44, height: 44)
                .foregroundStyle(.secondary)
            Text("Nenhuma tarefa por hoje ainda.\nAdicione uma e comece a encher a caneca ☕")
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
    }
}

private struct TaskRow: View {
    @Environment(AppStore.self) private var store
    let task: TaskDTO
    @State private var hovering = false

    var body: some View {
        HStack(spacing: 10) {
            Button {
                store.toggle(task)
            } label: {
                Image(systemName: task.isDone ? "checkmark.circle.fill" : "circle")
                    .font(.body)
                    .foregroundStyle(task.isDone ? Color.mugTeal : .secondary)
                    .contentTransition(.symbolEffect(.replace))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(task.isDone ? "Desmarcar \(task.title)" : "Marcar \(task.title) como feita")

            Text(task.title)
                .strikethrough(task.isDone, color: .secondary)
                .foregroundStyle(task.isDone ? .secondary : .primary)

            Spacer(minLength: 0)

            if task.priority == .high && !task.isDone {
                Image(systemName: "flag.fill")
                    .font(.caption2)
                    .foregroundStyle(.orange)
                    .help("Prioridade alta")
                    .accessibilityLabel("Prioridade alta")
            }
            if store.isOverdue(task) {
                Text("atrasada")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.red)
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(Color.red.opacity(0.12), in: Capsule())
                    .accessibilityLabel("Atrasada")
            }
        }
        .padding(.horizontal, 8).padding(.vertical, 6)
        .background(
            hovering ? Color.primary.opacity(0.05) : Color.clear,
            in: RoundedRectangle(cornerRadius: 7)
        )
        .onHover { hovering = $0 }
        .contextMenu {
            Button("Apagar", role: .destructive) { store.delete(task) }
            Menu("Prioridade") {
                ForEach(TaskPriority.allCases, id: \.self) { priority in
                    Button(label(for: priority)) { store.setPriority(task, priority) }
                }
            }
        }
    }

    private func label(for priority: TaskPriority) -> String {
        switch priority {
        case .low: return "Baixa"
        case .normal: return "Normal"
        case .high: return "Alta"
        }
    }
}
