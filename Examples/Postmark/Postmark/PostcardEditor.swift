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
                VStack(spacing: 0) {
                    TravelPrint(artwork: draft.artwork)
                    fields
                        .padding(22)
                }
                .disabled(isSaving)
                .frame(maxWidth: 620)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color.stationery.ignoresSafeArea())
            .toolbarBackground(draft.artwork.tint, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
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

    private var fields: some View {
        VStack(alignment: .leading, spacing: 20) {
            Picker("Illustration", selection: $draft.artwork) {
                ForEach(Postcard.Print.allCases, id: \.self) { artwork in
                    Text(artwork.rawValue)
                }
            }
            .pickerStyle(.segmented)
            TextField("Place", text: $draft.place)
                .font(.custom("ArchivoRoman-Black", size: 32, relativeTo: .title))
                .tracking(-1)
                .accessibilityLabel("Place")
            DatePicker("Date", selection: $draft.date, displayedComponents: .date)
            Divider()
            TextField("Something to remember…", text: $draft.message, axis: .vertical)
                .font(.custom("Manrope-SemiBold", size: 20, relativeTo: .title3))
                .lineLimit(4...12)
                .accessibilityLabel("Postcard message")
            Divider()
            VStack(alignment: .leading, spacing: 6) {
                if draft.hasParagraphBreak {
                    Text("Remove the line breaks to save.").foregroundStyle(.red)
                } else {
                    Text("Write one English paragraph.")
                }
                Text("\(draft.message.count) / 4,000 characters")
                    .foregroundStyle(draft.message.count > 4_000 ? Color.red : Color.pine)
                Text("Postcards stay in your album on this device.")
            }
            .font(.custom("Manrope-SemiBold", size: 14, relativeTo: .footnote))
        }
        .foregroundStyle(Color.pine)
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
