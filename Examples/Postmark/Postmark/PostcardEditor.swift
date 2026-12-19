import SwiftUI

struct PostcardEditor: View {
    let title: String
    let original: Postcard
    let save: (Postcard) async throws -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var draft: Postcard
    @State private var isSaving = false
    @State private var saveFailed = false
    @State private var confirmDiscard = false

    init(title: String, postcard: Postcard, save: @escaping (Postcard) async throws -> Void) {
        self.title = title
        self.original = postcard
        self.save = save
        _draft = State(initialValue: postcard)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    TravelPrint(artwork: draft.artwork)
                        .padding(8)
                        .background(Color.stationery)
                        .shadow(color: .ink.opacity(0.12), radius: 4, y: 3)
                    Picker("Illustration", selection: $draft.artwork) {
                        ForEach(Postcard.Print.allCases, id: \.self) { artwork in
                            Text(artwork.rawValue)
                        }
                    }
                    .pickerStyle(.segmented)
                    TextField("Place", text: $draft.place)
                        .font(.system(.title2, design: .serif, weight: .bold))
                        .accessibilityLabel("Place")
                    DatePicker("Date", selection: $draft.date, displayedComponents: .date)
                    Divider()
                    TextField("Something to remember…", text: $draft.message, axis: .vertical)
                        .font(.system(.title3, design: .serif).italic())
                        .lineLimit(5...12)
                        .accessibilityLabel("Postcard message")
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Write one English paragraph.")
                            .foregroundStyle(draft.hasParagraphBreak ? Color.vermilion : Color.ink)
                        if draft.hasParagraphBreak {
                            Text("Remove the line breaks to save.").foregroundStyle(Color.vermilion)
                        }
                        Text("\(draft.message.count) / 4,000 characters")
                            .foregroundStyle(draft.message.count > 4_000 ? Color.vermilion : Color.ink)
                        Text("Postcards stay in your album on this device.")
                    }
                    .font(.footnote)
                }
                .disabled(isSaving)
                .padding(22)
                .frame(maxWidth: 560)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color.linen.ignoresSafeArea())
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        if draft == original { dismiss() } else { confirmDiscard = true }
                    }
                    .disabled(isSaving)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { Task { await saveDraft() } }
                        .disabled(isSaving || !draft.canSave)
                }
            }
        }
        .interactiveDismissDisabled(isSaving || draft != original)
        .alert("Discard changes?", isPresented: $confirmDiscard) {
            Button("Discard", role: .destructive) { dismiss() }
            Button("Keep writing", role: .cancel) {}
        }
        .alert("Couldn’t save this postcard", isPresented: $saveFailed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Your draft is still here. Check your available storage and try again.")
        }
    }

    private func saveDraft() async {
        isSaving = true
        defer { isSaving = false }
        do {
            try await save(draft)
            dismiss()
        } catch {
            saveFailed = true
        }
    }
}
