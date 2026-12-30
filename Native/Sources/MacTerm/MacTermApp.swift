#if os(macOS)
import SwiftUI
import MacTermCore

@main
struct MacTermApp: App {
    var body: some Scene {
        Window("MacTerm", id: "workspace") {
            Workspace().frame(minWidth: 740, minHeight: 450)
        }
    }
}

struct Workspace: View {
    private let file = ProfileFile(url: URL.applicationSupportDirectory
        .appending(path: "MacTermNative/profiles.json"))
    @State private var machines: [Machine] = []
    @State private var selection: UUID?
    @State private var draft: Machine?
    @State private var query = ""
    @State private var loadError: String?
    @State private var confirmDeletion = false
    @State private var deletionError: String?

    private var selected: Machine? { machines.first { $0.id == selection } }

    var body: some View {
        NavigationSplitView {
            List(selection: $selection) {
                Section("Machines") {
                    ForEach(machines.filter { $0.matches(query) }) { machine in
                        Label(machine.name, systemImage: "desktopcomputer").tag(machine.id)
                    }
                }
            }
            .searchable(text: $query, prompt: "Find a machine")
            .toolbar {
                Button { draft = Machine() } label: { Label("New machine", systemImage: "plus") }
                    .keyboardShortcut("n")
                    .disabled(loadError != nil)
            }
        } detail: {
            if let error = loadError {
                Text("Profiles could not be read. Editing is disabled to preserve your data.\n\(error)").padding()
            } else if let machine = selected {
                VStack(alignment: .leading, spacing: 16) {
                    Text(machine.name).font(.largeTitle.bold())
                    Text("\(machine.user)@\(machine.host)").font(.body.monospaced()).textSelection(.enabled)
                    Divider()
                    ForEach(Service.allCases) { service in
                        HStack {
                            Text(service.rawValue).bold()
                            if service == machine.preferred { Text("Default").foregroundStyle(.secondary) }
                            Spacer()
                            Text(String(machine.port(service))).monospacedDigit()
                        }
                    }
                    Divider()
                    Text("Profile preview · Sessions are not yet embedded. Use mt-connect for SSH or SFTP.")
                        .foregroundStyle(.secondary)
                    HStack {
                        Button("Edit") { draft = machine }
                        Button("Delete", role: .destructive) { confirmDeletion = true }
                    }
                    if let error = deletionError { Text(error).foregroundColor(.red) }
                }
                .padding(32)
                .confirmationDialog("Delete this machine?", isPresented: $confirmDeletion) {
                    Button("Delete profile", role: .destructive) {
                        do {
                            let updated = machines.filter { $0.id != machine.id }
                            try file.save(updated)
                            machines = updated
                            selection = updated.first?.id
                            deletionError = nil
                        } catch { deletionError = error.localizedDescription }
                    }
                }
            } else {
                VStack(spacing: 14) {
                    Image(systemName: "terminal").font(.system(size: 44)).foregroundStyle(Color.accentColor)
                    Text("MacTerm").font(.largeTitle.bold())
                    Text("Select a machine or add a connection profile.").foregroundStyle(.secondary)
                    Button("New machine") { draft = Machine() }.buttonStyle(.borderedProminent)
                }
            }
        }
        .onAppear {
            do { machines = try file.load(); selection = machines.first?.id }
            catch { loadError = error.localizedDescription }
        }
        .sheet(item: $draft) { machine in
            Editor(machine: machine) { updated in
                let next = (machines.filter { $0.id != updated.id } + [updated])
                    .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
                try file.save(next)
                machines = next
                query = ""
                selection = updated.id
                draft = nil
            }
        }
    }
}

struct Editor: View {
    @Environment(\.dismiss) private var dismiss
    @State var machine: Machine
    let save: (Machine) throws -> Void
    @State private var problem: String?
    @State private var ports: [String: String] = [:]

    var body: some View {
        VStack {
            Form {
                Section("Machine") {
                    TextField("Name", text: $machine.name)
                    TextField("Host", text: $machine.host)
                    TextField("Username", text: $machine.user)
                    Picker("Preferred service", selection: $machine.preferred) {
                        ForEach(Service.allCases) { Text($0.rawValue).tag($0) }
                    }
                }
                Section("Ports") {
                    ForEach(Service.allCases) { service in
                        TextField(service.rawValue, text: $ports[service.rawValue, default: String(machine.port(service))])
                    }
                }
            }.formStyle(.grouped)
            if let problem { Text(problem).foregroundColor(.red) }
            HStack {
                Spacer()
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Save") {
                    do {
                        for (key, value) in ports {
                            guard let number = Int(value) else { throw Machine.Problem.invalid }
                            machine.ports[key] = number
                        }
                        try save(machine)
                    } catch { problem = error.localizedDescription }
                }.keyboardShortcut(.defaultAction)
            }.padding()
        }.frame(width: 430, height: 500)
    }
}
#else
@main
struct MacTermApp {
    static func main() { print("The MacTerm desktop requires macOS.") }
}
#endif
