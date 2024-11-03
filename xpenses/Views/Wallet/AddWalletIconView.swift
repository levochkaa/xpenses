// AddWalletIconView.swift

import SwiftUI
import SwiftData
import PhotosUI

struct ImageWithData: Transferable {
    let image: Image
    let data: Data
    
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(importedContentType: .image) { data in
            guard let uiImage = UIImage(data: data) else {
                throw NSError(domain: "Corrupted data", code: 0)
            }
            return ImageWithData(image: Image(uiImage: uiImage), data: data)
        }
    }
}

struct AddWalletIconView: View {
    private let icon: DynamicWalletIcon?
    
    @State var name = ""
    @State var image: Image?
    
    init(icon: DynamicWalletIcon?) {
        self.icon = icon
        if let icon {
            self._name = State(initialValue: icon.name)
            self._image = State(initialValue: icon.optionalImage)
        }
    }
    
    @State private var loadImageTask: Task<Void, Never>?
    @State private var item: PhotosPickerItem?
    @State private var data: Data?
    
    @FocusState private var focused
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelActor) private var modelActor
    
    var body: some View {
        NavigationStack {
            VStack {
                if let imageName = icon?.imageName {
                    Button("Reset") {
                        guard let uiImage = UIImage(named: "walletIcons/\(imageName)"), let pngData = uiImage.pngData() else { return }
                        image = Image(uiImage: uiImage)
                        data = pngData
                    }
                    .bold()
                }
                
                PhotosPicker(selection: $item, matching: .images) {
                    (image ?? Image(systemName: "plus.circle.fill"))
                        .resizable()
                        .scaledToFit()
                        .clipShape(.rect(cornerRadius: 32))
                        .padding(32)
                }
                .onChange(of: [item ?? .init(itemIdentifier: "")]) { _, items in
                    guard let item = items.first else { return }
                    loadImageTask?.cancel()
                    loadImageTask = Task {
                        guard let imageWithData = try? await item.loadTransferable(type: ImageWithData.self) else { return }
                        await MainActor.run {
                            self.image = imageWithData.image
                            self.data = imageWithData.data
                        }
                    }
                }
                
                TextField("Name", text: $name)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .focused($focused)
                    .onAppear {
                        if icon == nil { focused = true }
                    }
                    .multilineTextAlignment(.center)
                    .font(.largeTitle)
                    .bold()
                    .padding(.bottom)
            }
            .navigationBarTitleDisplayMode(.inline)
            .navigationTitle("\(icon == nil ? "Add" : "Edit") icon".localized)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(systemImage: "xmark") {
                        dismiss()
                    }
                    .bold()
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    Button(systemImage: "checkmark", action: save)
                        .bold()
                        .disabled(name.isEmpty || data == nil)
                }
            }
        }
    }
    
    func save() {
        if let icon {
            Task.background {
                await modelActor.edit(model: icon) {
                    $0.name = await name
                    if let data = await data {
                        $0.imageData = data
                    }
                }
            }
        } else if let data {
            Task.background {
                await modelActor.add(
                    model: DynamicWalletIcon(
                        name: name,
                        imageData: data
                    )
                )
            }
        }
        dismiss()
    }
}
