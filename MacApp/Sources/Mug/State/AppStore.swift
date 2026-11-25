import SwiftUI
import AppKit
import Foundation
import MugKit

/// Estado central do app: resumo do dia, chat e configurações.
@MainActor
@Observable
final class AppStore {
    static let shared = AppStore()

    // Resumo de HOJE — sempre hoje, alimenta a caneca da barra de menus.
    var summary = TodaySummaryDTO()
    var isLoading = false
    var hasLoadedOnce = false
    var error: String?
    var backendDown = false

    // Dia em exibição no painel/janela (navegável). Tarefas e agenda do dia.
    var viewDate: Date = Calendar.current.startOfDay(for: Date())
    var viewTasks: [TaskDTO] = []
    var viewEvents: [EventDTO] = []

    // Chat
    var chatMessages: [ChatMessageDTO] = []
    var isChatThinking = false
    var chatError: String?

    // Configurações
    var baseURLString: String {
        didSet {
            UserDefaults.standard.set(baseURLString, forKey: "baseURL")
            reconfigure()
        }
    }
    var token: String {
        didSet {
            Keychain.setToken(token)
            reconfigure()
        }
    }

    private let client: APIClient
    private var timerTask: Task<Void, Never>?

    private init() {
        let savedURL = UserDefaults.standard.string(forKey: "baseURL") ?? "http://127.0.0.1:8080"
        let savedToken = Keychain.token()
        self.baseURLString = savedURL
        self.token = savedToken
        let url = URL(string: savedURL) ?? URL(string: "http://127.0.0.1:8080")!
        self.client = APIClient(baseURL: url, token: savedToken)
        observeSystem()
    }

    // MARK: - Configuração

    private func reconfigure() {
        guard let url = URL(string: baseURLString) else { return }
        let token = self.token
        Task { await client.configure(baseURL: url, token: token) }
    }

    private func interval(for day: Date) -> (start: Date, end: Date) {
        let cal = Calendar.current
        let start = cal.startOfDay(for: day)
        let end = cal.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86_400)
        return (start, end)
    }

    private var todayInterval: (start: Date, end: Date) { interval(for: Date()) }

    var isViewingToday: Bool { Calendar.current.isDateInToday(viewDate) }

    /// Rótulo do dia em exibição: "Hoje", "Amanhã", "Ontem" ou a data por extenso.
    var viewDateLabel: String {
        let cal = Calendar.current
        if cal.isDateInToday(viewDate) { return "Hoje" }
        if cal.isDateInTomorrow(viewDate) { return "Amanhã" }
        if cal.isDateInYesterday(viewDate) { return "Ontem" }
        return Formatters.longWeekday(viewDate).capitalizedFirst
    }

    // MARK: - Atualização

    func refresh() {
        Task { await performRefresh() }
    }

    /// Atualiza o resumo de hoje (caneca) e o dia em exibição.
    func performRefresh() async {
        isLoading = true
        defer { isLoading = false }
        await refreshTodaySummary()
        await loadViewedDay()
    }

    /// Busca HOJE para a caneca da barra de menus.
    private func refreshTodaySummary() async {
        let (start, end) = todayInterval
        do {
            self.summary = try await client.today(start: start, end: end)
            self.error = nil
            self.backendDown = false
            self.hasLoadedOnce = true
        } catch let apiError as APIError {
            self.error = apiError.errorDescription
            self.backendDown = (apiError == .noConnection)
        } catch {
            self.error = error.localizedDescription
            self.backendDown = true
        }
    }

    /// Carrega tarefas e agenda do dia em exibição.
    private func loadViewedDay() async {
        if isViewingToday {
            viewTasks = summary.tasks
            viewEvents = summary.events
            return
        }
        let (start, end) = interval(for: viewDate)
        do {
            async let eventsCall = client.events(start: start, end: end)
            async let tasksCall = client.tasks(includeDone: true)
            let events = try await eventsCall
            let allTasks = try await tasksCall

            viewEvents = events
            viewTasks = allTasks
                .filter { task in
                    if let due = task.dueDate, due >= start, due < end { return true }
                    if let done = task.completedAt, done >= start, done < end { return true }
                    return false
                }
                .sorted { a, b in
                    if a.isDone != b.isDone { return !a.isDone }
                    return (a.dueDate ?? .distantFuture) < (b.dueDate ?? .distantFuture)
                }
            self.error = nil
            self.backendDown = false
        } catch let apiError as APIError {
            self.error = apiError.errorDescription
            self.backendDown = (apiError == .noConnection)
        } catch {
            self.error = error.localizedDescription
            self.backendDown = true
        }
    }

    // MARK: - Navegação por dia

    func goToPreviousDay() { shiftDay(by: -1) }
    func goToNextDay() { shiftDay(by: 1) }
    func goToToday() {
        viewDate = Calendar.current.startOfDay(for: Date())
        Task { await loadViewedDay() }
    }

    private func shiftDay(by days: Int) {
        let cal = Calendar.current
        if let next = cal.date(byAdding: .day, value: days, to: viewDate) {
            viewDate = cal.startOfDay(for: next)
        }
        Task { await loadViewedDay() }
    }

    func startAutoRefresh() {
        timerTask?.cancel()
        timerTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(60))
                await self?.performRefresh()
            }
        }
    }

    // MARK: - Tarefas

    func addTask(title: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        // Ao adicionar num dia navegado, a tarefa fica com prazo naquele dia
        // (meio-dia) para aparecer ali; em "Hoje", fica sem prazo.
        let due: Date? = isViewingToday
            ? nil
            : Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: viewDate)
        Task {
            do {
                _ = try await client.createTask(TaskDTO(title: trimmed, dueDate: due))
                await performRefresh()
            } catch {
                report(error)
            }
        }
    }

    func toggle(_ task: TaskDTO) {
        guard let id = task.id else { return }
        let newValue = !task.isDone
        // Atualização otimista.
        mutate(id: id) { item in
            item.isDone = newValue
            item.completedAt = newValue ? Date() : nil
        }
        Task {
            do {
                _ = try await client.patchTask(id: id, TaskPatch(isDone: newValue))
                await performRefresh()
            } catch {
                await performRefresh() // reverte buscando o estado real
                report(error)
            }
        }
    }

    func delete(_ task: TaskDTO) {
        guard let id = task.id else { return }
        viewTasks.removeAll { $0.id == id }
        Task {
            do {
                try await client.deleteTask(id: id)
                await performRefresh()
            } catch {
                await performRefresh()
                report(error)
            }
        }
    }

    func setPriority(_ task: TaskDTO, _ priority: TaskPriority) {
        guard let id = task.id else { return }
        mutate(id: id) { $0.priority = priority }
        Task {
            do {
                _ = try await client.patchTask(id: id, TaskPatch(priority: priority))
                await performRefresh()
            } catch {
                await performRefresh()
                report(error)
            }
        }
    }

    private func mutate(id: UUID, _ change: (inout TaskDTO) -> Void) {
        if let index = viewTasks.firstIndex(where: { $0.id == id }) {
            change(&viewTasks[index])
        }
        // Mantém o resumo de hoje em sincronia para a caneca.
        if let index = summary.tasks.firstIndex(where: { $0.id == id }) {
            change(&summary.tasks[index])
        }
    }

    // MARK: - Captura

    func capture(text: String) async -> String {
        let request = CaptureRequest(text: text, timeZone: TimeZone.current.identifier, now: Date())
        do {
            let response = try await client.capture(request)
            await performRefresh()
            switch response.kind {
            case .task:
                return "Anotado na Mug ☕ \(response.task?.title ?? text)"
            case .event:
                if let event = response.event {
                    return "Na agenda ☕ \(Formatters.shortDayTime(event.startsAt)) — \(event.title)"
                }
                return "Na agenda ☕"
            }
        } catch {
            return (error as? APIError)?.errorDescription ?? "Não consegui anotar agora."
        }
    }

    // MARK: - Chat

    func sendChat(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !isChatThinking else { return }
        chatMessages.append(ChatMessageDTO(role: .user, content: trimmed))
        isChatThinking = true
        chatError = nil
        let request = ChatRequest(messages: chatMessages, timeZone: TimeZone.current.identifier, now: Date())
        Task {
            defer { isChatThinking = false }
            do {
                let response = try await client.chat(request)
                chatMessages.append(ChatMessageDTO(role: .assistant, content: response.reply))
                if response.didChangeData { await performRefresh() }
            } catch {
                chatError = (error as? APIError)?.errorDescription ?? error.localizedDescription
            }
        }
    }

    func newChat() {
        chatMessages.removeAll()
        chatError = nil
    }

    // MARK: - Derivados para o ícone

    var doneTodayCount: Int { summary.tasks.filter { $0.isDone }.count }
    var pendingCount: Int { summary.pendingCount }

    /// Nível do café (0 vazio … 4 cheio) = feitas hoje / (pendentes + feitas hoje).
    /// A caneca enche conforme você conclui as tarefas do dia.
    var mugLevel: Int {
        let total = pendingCount + doneTodayCount
        guard total > 0 else { return 0 }
        let fraction = Double(doneTodayCount) / Double(total)
        return Int((fraction * 4).rounded())
    }

    /// Próximo compromisso ainda não começado.
    var nextEvent: EventDTO? {
        let now = Date()
        return summary.events
            .filter { $0.startsAt >= now }
            .min { $0.startsAt < $1.startsAt }
    }

    /// Uma tarefa está atrasada se tem prazo anterior ao início de hoje e não foi feita.
    func isOverdue(_ task: TaskDTO) -> Bool {
        guard !task.isDone, let due = task.dueDate else { return false }
        return due < todayInterval.start
    }

    // MARK: - Helpers

    private func report(_ error: any Error) {
        self.error = (error as? APIError)?.errorDescription ?? error.localizedDescription
    }

    private func observeSystem() {
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in await self?.performRefresh() }
        }
    }
}
