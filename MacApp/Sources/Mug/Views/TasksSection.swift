import SwiftUI
import MugKit

struct TasksSection: View {
    @Environment(AppStore.self) private var store
    @State private var newTitle = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Tarefas")
                .font(.subheadline).bold()
                .foregroundStyle(.secondary)

            if store.summary.tasks.isEmpty {
                emptyState
            } else {
                ForEach(store.summary.tasks) { task in
                    TaskRow(task: task)
                }
            }

            TextField("Nova tarefa…", text: $newTitle)
                .textFieldStyle(.roundedBorder)
                .onSubmit {
                    store.addTask(title: newTitle)
                    newTitle = ""
                }
                .padding(.top, 2)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(nsImage: MugIcon.image(level: 0, steam: false))
                .resizable()
                .frame(width: 48, height: 48)
                .foregroundStyle(.secondary)
            Text("Nenhuma tarefa por hoje ainda. Adicione uma e comece a encher a caneca ☕")
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
    }
}

private struct TaskRow: View {
    @Environment(AppStore.self) private var store
    let task: TaskDTO

    var body: some View {
        HStack(spacing: 8) {
            Button {
                store.toggle(task)
            } label: {
                Image(systemName: task.isDone ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(task.isDone ? Color.accentColor : .secondary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(task.isDone ? "Desmarcar \(task.title)" : "Marcar \(task.title) como feita")

            Text(task.title)
                .strikethrough(task.isDone)
                .foregroundStyle(task.isDone ? .secondary : .primary)

            if store.isOverdue(task) {
                Image(systemName: "exclamationmark.circle.fill")
                    .foregroundStyle(.red)
                    .help("Atrasada")
                    .accessibilityLabel("Atrasada")
            }
            if task.priority == .high && !task.isDone {
                Image(systemName: "flag.fill")
                    .foregroundStyle(.orange)
                    .help("Prioridade alta")
                    .accessibilityLabel("Prioridade alta")
            }
            Spacer(minLength: 0)
        }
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
