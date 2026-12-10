import SwiftUI

// StudyHelper — App Showcase edition (iOS 17+)
// Автор: Тохтар Азамат

enum TaskPriority: String, CaseIterable, Codable, Identifiable {
    case low = "Низкий", normal = "Обычный", high = "Высокий"
    var id: String { rawValue }
    var color: Color { switch self { case .low: return .green; case .normal: return .blue; case .high: return .orange } }
}

struct StudyTask: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var subject: String
    var details: String
    var dueDate: Date
    var isCompleted: Bool = false
    // Optional preserves compatibility with the original saved JSON.
    var priority: TaskPriority? = nil
    var effectivePriority: TaskPriority { priority ?? .normal }
    var overdue: Bool { !isCompleted && dueDate < Calendar.current.startOfDay(for: .now) }
}

final class TaskStore: ObservableObject {
    @Published var tasks: [StudyTask] = [] {
        didSet { save() }
    }

    private let storageKey = "studyhelper.tasks.v1"

    init() {
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode([StudyTask].self, from: data) {
            tasks = decoded
        } else {
            let calendar = Calendar.current
            tasks = [
                StudyTask(title: "Лабораторная работа № 8", subject: "Программирование", details: "Завершить лабораторную работу и загрузить отчёт в Canvas.", dueDate: calendar.date(byAdding: .day, value: 1, to: .now) ?? .now),
                StudyTask(title: "Подготовить презентацию", subject: "Проектирование приложений", details: "Подготовить экраны и описание проекта StudyHelper.", dueDate: calendar.date(byAdding: .day, value: 3, to: .now) ?? .now),
                StudyTask(title: "Повторить материал", subject: "Дискретная математика", details: "Повторить лекции и решить задачи.", dueDate: calendar.date(byAdding: .day, value: 5, to: .now) ?? .now)
            ]
        }
    }

    var upcoming: [StudyTask] {
        tasks.filter { !$0.isCompleted }.sorted { $0.dueDate < $1.dueDate }
    }

    var completedCount: Int { tasks.filter(\.isCompleted).count }

    func add(title: String, subject: String, details: String, dueDate: Date, priority: TaskPriority = .normal) {
        tasks.append(StudyTask(title: title, subject: subject, details: details, dueDate: dueDate, priority: priority))
    }

    var progress: Double { tasks.isEmpty ? 0 : Double(completedCount) / Double(tasks.count) }
    var overdueCount: Int { tasks.filter(\.overdue).count }
    func update(_ task: StudyTask) {
        guard let index = tasks.firstIndex(where: { $0.id == task.id }) else { return }
        tasks[index] = task
    }

    func toggle(_ id: UUID) {
        guard let index = tasks.firstIndex(where: { $0.id == id }) else { return }
        tasks[index].isCompleted.toggle()
    }

    func delete(_ id: UUID) {
        tasks.removeAll { $0.id == id }
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(tasks) else { return }
        UserDefaults.standard.set(data, forKey: storageKey)
    }
}

@main
struct StudyHelperApp: App {
    @StateObject private var store = TaskStore()

    var body: some Scene {
        WindowGroup {
            MainView()
                .environmentObject(store)
                .environment(\.locale, Locale(identifier: "ru_RU"))
                .tint(.indigo)
        }
    }
}

struct MainView: View {
    @State private var selection = 0
    @State private var showAdd = false

    var body: some View {
        TabView(selection: $selection) {
            NavigationStack {
                DashboardView(showAdd: $showAdd, selection: $selection)
            }
            .tabItem { Label("Главная", systemImage: "house.fill") }
            .tag(0)

            NavigationStack {
                TaskListView()
            }
            .tabItem { Label("Задания", systemImage: "checklist") }
            .tag(1)

            NavigationStack {
                SubjectsView()
            }
            .tabItem { Label("Предметы", systemImage: "books.vertical.fill") }
            .tag(2)

            NavigationStack { CalendarScreen() }
                .tabItem { Label("Календарь", systemImage: "calendar") }
                .tag(3)
        }
        .sheet(isPresented: $showAdd) {
            NavigationStack { AddTaskView() }
        }
    }
}

struct DashboardView: View {
    @EnvironmentObject private var store: TaskStore
    @Binding var showAdd: Bool
    @Binding var selection: Int

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Привет! 👋")
                        .font(.title.bold())
                    Text("Все твои учебные дела в одном месте")
                        .foregroundStyle(.secondary)
                }

                HStack(spacing: 12) {
                    statCard("Осталось", value: store.upcoming.count, icon: "clock", color: .orange)
                    statCard("Выполнено", value: store.completedCount, icon: "checkmark.circle", color: .green)
                }

                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Label("Учебный прогресс", systemImage: "chart.bar.fill").font(.headline)
                        Spacer()
                        Text("\(Int(store.progress * 100))%").font(.title2.bold()).foregroundStyle(.indigo)
                    }
                    ProgressView(value: store.progress).tint(.indigo)
                    Text("\(store.completedCount) из \(store.tasks.count) заданий выполнено").font(.caption).foregroundStyle(.secondary)
                    if store.overdueCount > 0 {
                        Label("Просрочено: \(store.overdueCount)", systemImage: "exclamationmark.circle.fill").foregroundStyle(.red).font(.subheadline)
                    }
                }
                .padding(18)
                .background(Color.indigo.opacity(0.08), in: RoundedRectangle(cornerRadius: 18))

                VStack(alignment: .leading, spacing: 12) {
                    Label("Ближайший дедлайн", systemImage: "calendar.badge.clock")
                        .font(.headline)
                    if let task = store.upcoming.first {
                        NavigationLink {
                            TaskDetailView(taskID: task.id)
                        } label: {
                            VStack(alignment: .leading, spacing: 9) {
                                Text(task.title)
                                    .font(.title3.bold())
                                Text(task.subject)
                                    .foregroundStyle(.secondary)
                                Label(task.dueDate.formatted(.dateTime.day().month(.abbreviated).year().locale(Locale(identifier: "ru_RU"))), systemImage: "calendar")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.orange)
                                Text("Посмотреть задание")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.indigo)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(18)
                            .background(Color.indigo.opacity(0.08), in: RoundedRectangle(cornerRadius: 18))
                        }
                        .buttonStyle(.plain)
                    } else {
                        ContentUnavailableView("Всё выполнено!", systemImage: "checkmark.seal", description: Text("Новых заданий пока нет"))
                    }
                }

                Button {
                    showAdd = true
                } label: {
                    Label("Добавить задание", systemImage: "plus.circle.fill")
                        .frame(maxWidth: .infinity)
                        .padding(8)
                }
                .buttonStyle(.borderedProminent)

                Button {
                    selection = 1
                } label: {
                    HStack {
                        Text("Все задания")
                        Spacer()
                        Image(systemName: "arrow.right")
                    }
                    .font(.headline)
                }
            }
            .padding()
        }
        .navigationTitle("StudyHelper")
    }

    private func statCard(_ title: String, value: Int, icon: String, color: Color) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(color)
            VStack(alignment: .leading) {
                Text("\(value)").font(.title2.bold())
                Text(title).font(.caption).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
    }
}

struct TaskListView: View {
    @EnvironmentObject private var store: TaskStore
    @State private var showAdd = false
    @State private var filter = "Активные"
    @State private var search = ""
    @State private var highOnly = false
    private var visible: [StudyTask] {
        store.tasks.filter { task in
            let status = filter == "Все" || (filter == "Готовые" ? task.isCompleted : !task.isCompleted)
            let matches = search.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || [task.title, task.subject, task.details].contains { $0.localizedCaseInsensitiveContains(search) }
            return status && matches && (!highOnly || task.effectivePriority == .high)
        }.sorted { $0.dueDate < $1.dueDate }
    }

    var body: some View {
        List {
            Section {
                Picker("Статус", selection: $filter) {
                    ForEach(["Активные", "Все", "Готовые"], id: \.self) { Text($0) }
                }.pickerStyle(.segmented)
                Toggle("Только высокий приоритет", isOn: $highOnly)
            }

            if visible.isEmpty {
                ContentUnavailableView("Нет заданий", systemImage: "tray", description: Text("Добавь новую учебную работу"))
            } else {
                ForEach(visible) { task in
                    NavigationLink {
                        TaskDetailView(taskID: task.id)
                    } label: {
                        TaskRow(task: task)
                    }
                    .swipeActions(edge: .leading, allowsFullSwipe: true) {
                        Button { store.toggle(task.id) } label: {
                            Label(task.isCompleted ? "Вернуть" : "Готово", systemImage: task.isCompleted ? "arrow.uturn.backward" : "checkmark")
                        }.tint(.green)
                    }
                }
                .onDelete { offsets in
                    let ids = offsets.map { visible[$0].id }
                    ids.forEach(store.delete)
                }
            }
        }
        .navigationTitle("Мои задания")
        .searchable(text: $search, prompt: "Название или предмет")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showAdd = true } label: { Image(systemName: "plus") }
                    .accessibilityLabel("Добавить задание")
            }
        }
        .sheet(isPresented: $showAdd) {
            NavigationStack { AddTaskView() }
        }
    }
}

struct TaskRow: View {
    let task: StudyTask

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(task.isCompleted ? .green : .indigo)
            VStack(alignment: .leading, spacing: 5) {
                Text(task.title)
                    .font(.headline)
                    .strikethrough(task.isCompleted)
                Text(task.subject)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Label(task.dueDate.formatted(.dateTime.day().month(.abbreviated).year().locale(Locale(identifier: "ru_RU"))), systemImage: "calendar")
                    .font(.caption)
                    .foregroundStyle(task.isCompleted ? .green : (task.overdue ? .red : .orange))
                if !task.isCompleted {
                    Text(task.effectivePriority.rawValue + " приоритет")
                        .font(.caption2.weight(.semibold)).foregroundStyle(task.effectivePriority.color)
                }
            }
        }
        .padding(.vertical, 5)
    }
}

struct TaskDetailView: View {
    @EnvironmentObject private var store: TaskStore
    @Environment(\.dismiss) private var dismiss
    let taskID: UUID
    @State private var editing = false
    @State private var confirmDelete = false

    var body: some View {
        Group {
            if let task = store.tasks.first(where: { $0.id == taskID }) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        Text(task.title).font(.largeTitle.bold())
                        Label(task.subject, systemImage: "book.closed")
                        Label("Срок сдачи: \(task.dueDate.formatted(.dateTime.day().month(.wide).year().locale(Locale(identifier: "ru_RU"))))", systemImage: "calendar")
                        Label(task.effectivePriority.rawValue + " приоритет", systemImage: "flag.fill").foregroundStyle(task.effectivePriority.color)
                        if task.overdue { Label("Срок сдачи истёк", systemImage: "exclamationmark.circle").foregroundStyle(.red) }
                        Divider()
                        Text("Описание").font(.headline)
                        Text(task.details.isEmpty ? "Дополнительного описания нет" : task.details)
                            .foregroundStyle(.secondary)
                        if task.isCompleted {
                            Label("Задание выполнено", systemImage: "checkmark.seal.fill")
                                .font(.headline)
                                .foregroundStyle(.green)
                        }
                        Button {
                            store.toggle(taskID)
                        } label: {
                            Label(task.isCompleted ? "Вернуть в работу" : "Отметить выполненным", systemImage: task.isCompleted ? "arrow.uturn.backward" : "checkmark.circle.fill")
                                .frame(maxWidth: .infinity)
                                .padding(8)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                }
            } else {
                ContentUnavailableView("Задание не найдено", systemImage: "exclamationmark.triangle")
            }
        }
        .navigationTitle("Детали задания")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if store.tasks.contains(where: { $0.id == taskID }) {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button("Редактировать", systemImage: "pencil") { editing = true }
                        Button("Удалить", systemImage: "trash", role: .destructive) { confirmDelete = true }
                    } label: { Image(systemName: "ellipsis.circle") }
                    .accessibilityLabel("Действия с заданием")
                    .accessibilityIdentifier("task-actions")
                }
            }
        }
        .sheet(isPresented: $editing) {
            if let task = store.tasks.first(where: { $0.id == taskID }) {
                NavigationStack { AddTaskView(task: task) }
            }
        }
        .confirmationDialog("Удалить задание?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Удалить", role: .destructive) { store.delete(taskID); dismiss() }
        }
    }
}

struct AddTaskView: View {
    @EnvironmentObject private var store: TaskStore
    @Environment(\.dismiss) private var dismiss
    let task: StudyTask?
    @State private var title: String
    @State private var subject: String
    @State private var details: String
    @State private var dueDate: Date
    @State private var priority: TaskPriority
    init(task: StudyTask? = nil) {
        self.task = task
        _title = State(initialValue: task?.title ?? "")
        _subject = State(initialValue: task?.subject ?? "")
        _details = State(initialValue: task?.details ?? "")
        _dueDate = State(initialValue: task?.dueDate ?? .now)
        _priority = State(initialValue: task?.effectivePriority ?? .normal)
    }
    private var valid: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !subject.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    var body: some View {
        Form {
            Section("Задание") {
                TextField("Название задания", text: $title)
                TextField("Предмет", text: $subject)
                Menu("Выбрать существующий предмет") {
                    ForEach(Array(Set(store.tasks.map(\.subject) + ["Программирование", "Математика", "Английский язык"])).sorted(), id: \.self) { item in
                        Button(item) { subject = item }
                    }
                }
                TextField("Описание работы", text: $details, axis: .vertical).lineLimit(3...5)
                Picker("Приоритет", selection: $priority) {
                    ForEach(TaskPriority.allCases) { Text($0.rawValue).tag($0) }
                }.pickerStyle(.segmented)
                .accessibilityIdentifier("priority")
            }
            Section("Срок сдачи") {
                DatePicker("Дата", selection: $dueDate, displayedComponents: .date)
                HStack(spacing: 16) {
                    Button("Сегодня") { dueDate = .now }
                    Button("Завтра") { dueDate = Calendar.current.date(byAdding: .day, value: 1, to: .now) ?? .now }
                }.buttonStyle(.borderless)
            }
            Section {
                Button("Сохранить задание") {
                    let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
                    let cleanSubject = subject.trimmingCharacters(in: .whitespacesAndNewlines)
                    if var edited = task {
                        edited.title = cleanTitle; edited.subject = cleanSubject; edited.details = details
                        edited.dueDate = dueDate; edited.priority = priority
                        store.update(edited)
                    } else {
                        store.add(title: cleanTitle, subject: cleanSubject, details: details, dueDate: dueDate, priority: priority)
                    }
                    dismiss()
                }.frame(maxWidth: .infinity).disabled(!valid)
            }
        }
        .navigationTitle(task == nil ? "Новое задание" : "Редактирование")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarLeading) { Button("Отмена") { dismiss() } } }
    }
}

struct CalendarScreen: View {
    @EnvironmentObject private var store: TaskStore
    @State private var selectedDate = Date()
    private var dayTasks: [StudyTask] {
        store.tasks.filter { Calendar.current.isDate($0.dueDate, inSameDayAs: selectedDate) }.sorted { $0.dueDate < $1.dueDate }
    }
    var body: some View {
        List {
            Section {
                DatePicker("День", selection: $selectedDate, displayedComponents: .date)
                    .datePickerStyle(.graphical)
            }
            Section(selectedDate.formatted(.dateTime.day().month(.wide).year().locale(Locale(identifier: "ru_RU")))) {
                if dayTasks.isEmpty {
                    ContentUnavailableView("Нет дедлайнов", systemImage: "calendar.badge.checkmark", description: Text("На выбранный день заданий нет"))
                }
                ForEach(dayTasks) { task in
                    NavigationLink { TaskDetailView(taskID: task.id) } label: { TaskRow(task: task) }
                        .accessibilityIdentifier("day-" + task.title)
                }
            }
            Section("Предстоящие дедлайны") {
                ForEach(store.upcoming.filter { !$0.overdue }.prefix(5)) { task in
                    Button { selectedDate = task.dueDate } label: { TaskRow(task: task) }.buttonStyle(.plain)
                        .accessibilityIdentifier("upcoming-" + task.title)
                }
            }
        }.navigationTitle("Календарь")
    }
}

struct SubjectsView: View {
    @EnvironmentObject private var store: TaskStore

    private var subjects: [String] {
        Array(Set(store.tasks.map(\.subject))).sorted()
    }

    var body: some View {
        List(subjects, id: \.self) { subject in
            NavigationLink {
                List(store.tasks.filter { $0.subject == subject }.sorted { $0.dueDate < $1.dueDate }) { task in
                    NavigationLink {
                        TaskDetailView(taskID: task.id)
                    } label: {
                        TaskRow(task: task)
                    }
                }
                .navigationTitle(subject)
            } label: {
                Label(subject, systemImage: "book.closed.fill")
            }
        }
        .navigationTitle("Предметы")
    }
}
