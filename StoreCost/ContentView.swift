import PhotosUI
import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: ProductStore
    @State private var query = ""
    @State private var showingScanner = false
    @State private var editingProduct: Product?
    @State private var showingNewProduct = false
    @State private var detailProduct: Product?
    @State private var alertText: String?
    @State private var showingLogin = false

    private var matches: [Product] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return [] }
        return store.products.filter { $0.name.lowercased().contains(q) || $0.barcode.contains(q) }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(colors: [Color(red: 0.90, green: 0.95, blue: 1), Color(red: 0.96, green: 0.98, blue: 1), Color(red: 0.94, green: 0.95, blue: 1)], startPoint: .topLeading, endPoint: .bottomTrailing).ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 16) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("商品成本助手").font(.system(size: 27, weight: .bold, design: .rounded)).foregroundStyle(Color(red: 0.12, green: 0.22, blue: 0.35))
                                Text("实时扫码 · 云端商品 · 组合成本").font(.subheadline).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button { if store.authToken.isEmpty { showingLogin = true } else { store.logout(); showingLogin = true } } label: {
                                Image(systemName: store.authToken.isEmpty ? "person.crop.circle" : "rectangle.portrait.and.arrow.right")
                                    .font(.system(size: 19, weight: .semibold)).foregroundStyle(.blue).padding(12).background(.white.opacity(0.76), in: Circle())
                            }
                        }.padding(.horizontal, 3).padding(.top, 8)

                        glassCard {
                            HStack {
                                Label("模糊搜索", systemImage: "magnifyingglass").font(.headline)
                                Spacer()
                                Text(store.total, format: .currency(code: "CNY")).font(.system(size: 18, weight: .bold, design: .rounded)).foregroundStyle(.blue)
                                    .padding(.horizontal, 11).padding(.vertical, 7).background(.white.opacity(0.8), in: Capsule())
                            }
                            TextField("输入商品名称或条码，例如：可乐", text: $query)
                                .textInputAutocapitalization(.never).autocorrectionDisabled()
                                .padding(14).background(Color.white.opacity(0.7), in: RoundedRectangle(cornerRadius: 16))
                            Text(store.message).font(.caption).foregroundColor(store.message.contains("失败") ? .red : .secondary)
                            if !matches.isEmpty {
                                VStack(spacing: 0) {
                                    ForEach(matches) { product in
                                        HStack(spacing: 11) {
                                            ProductThumb(product: product, size: 54)
                                            VStack(alignment: .leading, spacing: 3) {
                                                Text(product.name).font(.subheadline.weight(.semibold)).lineLimit(2)
                                                Text("\(product.barcode.isEmpty ? "无条码" : product.barcode) · \(product.cost, format: .currency(code: "CNY"))")
                                                    .font(.caption).foregroundStyle(.secondary)
                                            }
                                            Spacer(minLength: 4)
                                            Button { withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { store.change(product, by: 1) } }
                                                label: { Label("加入", systemImage: "plus").font(.caption.bold()).labelStyle(.titleAndIcon).padding(.horizontal, 12).padding(.vertical, 10).foregroundStyle(.white).background(LinearGradient(colors: [.blue, Color(red: 0.37, green: 0.48, blue: 0.9)], startPoint: .topLeading, endPoint: .bottomTrailing), in: Capsule()) }
                                            .buttonStyle(.plain)
                                        }
                                        .contentShape(Rectangle()).onTapGesture { detailProduct = product }
                                        .padding(.vertical, 9)
                                        if product.id != matches.last?.id { Divider().overlay(.white.opacity(0.8)) }
                                    }
                                }
                            } else if !query.isEmpty {
                                Text("没有匹配的商品").font(.subheadline).foregroundStyle(.secondary).frame(maxWidth: .infinity).padding(.vertical, 12)
                            }
                        }

                        Button { showingScanner = true } label: {
                            Label("实时扫描 69 条码并添加", systemImage: "barcode.viewfinder")
                                .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 15)
                                .foregroundStyle(.white)
                                .background(LinearGradient(colors: [Color(red: 0.38, green: 0.68, blue: 0.97), Color(red: 0.39, green: 0.48, blue: 0.9)], startPoint: .leading, endPoint: .trailing), in: RoundedRectangle(cornerRadius: 18))
                                .shadow(color: .blue.opacity(0.18), radius: 12, y: 5)
                        }.buttonStyle(PressStyle())

                        glassCard {
                            HStack(spacing: 9) {
                                Text("已选商品").font(.headline)
                                Text("\(store.selected.count) 项").font(.caption.bold()).foregroundStyle(.blue).padding(.horizontal, 9).padding(.vertical, 5).background(.white.opacity(0.8), in: Capsule())
                                Spacer()
                                Button("清空") { withAnimation(.spring()) { store.clear() } }.font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                            }
                            if store.selected.isEmpty {
                                VStack(spacing: 8) {
                                    Image(systemName: "cart").font(.system(size: 26)).foregroundStyle(.blue.opacity(0.55))
                                    Text("还没有加入商品").font(.subheadline.weight(.medium)).foregroundStyle(.secondary)
                                    Text("搜索或扫描商品，成本会自动汇总").font(.caption).foregroundStyle(.tertiary)
                                }.frame(maxWidth: .infinity).padding(.vertical, 24)
                            } else {
                                ForEach(store.products.filter { store.selected[$0.id] != nil }) { product in
                                    HStack(spacing: 10) {
                                        ProductThumb(product: product, size: 48).onTapGesture { detailProduct = product }
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(product.name).font(.subheadline.weight(.semibold)).lineLimit(2)
                                            Text("\(product.cost, format: .currency(code: "CNY")) × \(store.selected[product.id] ?? 0)").font(.caption).foregroundStyle(.secondary)
                                        }.contentShape(Rectangle()).onTapGesture { detailProduct = product }
                                        Spacer(minLength: 3)
                                        Text(product.cost * Double(store.selected[product.id] ?? 0), format: .currency(code: "CNY")).font(.subheadline.bold())
                                        qtyButton("minus", product: product, delta: -1)
                                        qtyButton("plus", product: product, delta: 1)
                                    }.padding(.vertical, 7)
                                }
                            }
                        }

                        glassCard {
                            HStack {
                                Text("商品库").font(.headline)
                                Spacer()
                                Text("\(store.products.count) 件").font(.caption).foregroundStyle(.secondary)
                                Button { showingNewProduct = true } label: { Image(systemName: "plus").font(.headline).foregroundStyle(.white).frame(width: 34, height: 34).background(.blue.gradient, in: Circle()) }.buttonStyle(PressStyle())
                            }
                            ForEach(store.products) { product in
                                HStack(spacing: 10) {
                                    ProductThumb(product: product, size: 48)
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(product.name).font(.subheadline.weight(.semibold)).lineLimit(2)
                                        Text(product.barcode.isEmpty ? "无条码" : product.barcode).font(.caption).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Text(product.cost, format: .currency(code: "CNY")).font(.subheadline.bold())
                                }.contentShape(Rectangle()).onTapGesture { detailProduct = product }.padding(.vertical, 5)
                            }
                        }
                    }.padding(.horizontal, 16).padding(.bottom, 28)
                }
                .refreshable { await store.refresh() }
            }
            .toolbar(.hidden, for: .navigationBar)
            .task { if store.authToken.isEmpty { showingLogin = true } else { await store.refresh() } }
            .onChange(of: store.loginRequired) { required in
                if required { showingLogin = true }
            }
            .fullScreenCover(isPresented: $showingScanner) {
                BarcodeScanner { code in
                    showingScanner = false
                    Task { _ = await store.addScanned(code) }
                }.ignoresSafeArea()
            }
            .sheet(isPresented: $showingNewProduct) { ProductEditor() }
            .sheet(item: $editingProduct) { ProductEditor(product: $0) }
            .sheet(item: $detailProduct) { product in ProductDetail(product: product) }
            .sheet(isPresented: $showingLogin) { LoginSheet() }
            .alert("提示", isPresented: Binding(get: { alertText != nil }, set: { if !$0 { alertText = nil } })) {
                Button("好", role: .cancel) { alertText = nil }
            } message: { Text(alertText ?? "") }
        }
    }

    private func glassCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12, content: content)
            .padding(16).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 23))
            .overlay(RoundedRectangle(cornerRadius: 23).stroke(.white.opacity(0.8), lineWidth: 1))
            .shadow(color: Color.blue.opacity(0.07), radius: 12, y: 5)
    }

    private func qtyButton(_ symbol: String, product: Product, delta: Int) -> some View {
        Button { withAnimation(.spring(response: 0.28, dampingFraction: 0.65)) { store.change(product, by: delta) } }
            label: { Image(systemName: symbol).font(.system(size: 11, weight: .bold)).foregroundStyle(.blue).frame(width: 28, height: 28).background(.white.opacity(0.85), in: Circle()) }
            .buttonStyle(PressStyle())
    }
}

struct LoginSheet: View {
    @EnvironmentObject private var store: ProductStore
    @Environment(\.dismiss) private var dismiss
    @State private var username = ""
    @State private var password = ""
    @State private var error: String?
    @State private var busy = false

    var body: some View {
        NavigationStack {
            Form {
                Section("云端账号") {
                    TextField("账号", text: $username).textInputAutocapitalization(.never).autocorrectionDisabled()
                    SecureField("密码", text: $password)
                }
                if let error { Section { Text(error).foregroundStyle(.red) } }
                Section {
                    Button { Task { await submit() } } label: {
                        HStack { Spacer(); if busy { ProgressView() } else { Text("登录云端商品库").fontWeight(.semibold) }; Spacer() }
                    }.disabled(busy)
                }
            }
            .navigationTitle("登录").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("关闭") { dismiss() }.disabled(store.authToken.isEmpty) } }
        }
        .interactiveDismissDisabled(store.authToken.isEmpty)
    }

    private func submit() async {
        busy = true; defer { busy = false }
        do { try await store.login(username: username, password: password); dismiss() }
        catch { self.error = error.localizedDescription }
    }
}

struct ProductThumb: View {
    let product: Product
    let size: CGFloat
    @EnvironmentObject private var store: ProductStore
    var body: some View {
        SecureRemoteImage(url: product.imageURL, token: store.authToken, contentMode: .fill, placeholder: Image(systemName: "shippingbox").font(.system(size: 20)).foregroundStyle(.blue.opacity(0.55)))
        .frame(width: size, height: size).clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(.white.opacity(0.8), lineWidth: 1))
    }
}

struct SecureRemoteImage<Placeholder: View>: View {
    let url: URL?
    let token: String
    let contentMode: ContentMode
    @ViewBuilder var placeholder: () -> Placeholder
    @State private var image: UIImage?
    @State private var failed = false

    init(url: URL?, token: String, contentMode: ContentMode = .fit, @ViewBuilder placeholder: @escaping () -> Placeholder) {
        self.url = url; self.token = token; self.contentMode = contentMode; self.placeholder = placeholder
    }

    var body: some View {
        Group {
            if let image { Image(uiImage: image).resizable().aspectRatio(contentMode: contentMode) }
            else { placeholder() }
        }
        .task(id: url?.absoluteString + token) {
            guard let url, !token.isEmpty else { image = nil; return }
            do {
                var request = URLRequest(url: url)
                request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
                let (data, response) = try await URLSession.shared.data(for: request)
                guard (response as? HTTPURLResponse)?.statusCode == 200, let loaded = UIImage(data: data) else { failed = true; return }
                image = loaded; failed = false
            } catch { failed = true }
        }
    }
}

struct ProductDetail: View {
    let product: Product
    @EnvironmentObject private var store: ProductStore
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if product.imageURL != nil {
                        SecureRemoteImage(url: product.imageURL, token: store.authToken, contentMode: .fit) {
                            RoundedRectangle(cornerRadius: 20).fill(.quaternary).overlay(Image(systemName: "shippingbox").font(.largeTitle).foregroundStyle(.secondary))
                        }.frame(maxWidth: .infinity).frame(height: 320).clipShape(RoundedRectangle(cornerRadius: 20))
                    } else {
                        RoundedRectangle(cornerRadius: 20).fill(.quaternary).frame(height: 200).overlay(Text("还没有商品图片").foregroundStyle(.secondary))
                    }
                    Text(product.name).font(.title2.bold())
                    Label(product.barcode.isEmpty ? "无条码" : product.barcode, systemImage: "barcode")
                        .font(.subheadline).foregroundStyle(.secondary)
                    Text(product.cost, format: .currency(code: "CNY")).font(.largeTitle.bold()).foregroundStyle(.blue)
                }.padding(20)
            }.navigationTitle("商品详情").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("完成") { dismiss() } } }
        }
    }
}

struct ProductEditor: View {
    @EnvironmentObject private var store: ProductStore
    @Environment(\.dismiss) private var dismiss
    var product: Product?
    @State private var name = ""
    @State private var barcode = ""
    @State private var cost = ""
    @State private var picked: PhotosPickerItem?
    @State private var image: UIImage?
    @State private var saving = false
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("商品资料") {
                    TextField("商品名称", text: $name)
                    TextField("69 条码", text: $barcode).keyboardType(.numberPad)
                    TextField("成本价（元）", text: $cost).keyboardType(.decimalPad)
                }
                Section("商品图片") {
                    if let image { Image(uiImage: image).resizable().scaledToFit().frame(maxHeight: 230).clipShape(RoundedRectangle(cornerRadius: 14)) }
                    else if let product, product.imageURL != nil {
                        SecureRemoteImage(url: product.imageURL, token: store.authToken, contentMode: .fit) { EmptyView() }.frame(maxHeight: 230)
                    }
                    PhotosPicker(selection: $picked, matching: .images) { Label("选择商品图片", systemImage: "photo") }
                }
                if let error { Section { Text(error).foregroundStyle(.red) } }
                Section { Button { Task { await save() } } label: { HStack { Spacer(); if saving { ProgressView() } else { Text("保存到云端").fontWeight(.semibold) }; Spacer() } }.disabled(saving) }
            }
            .navigationTitle(product == nil ? "录入商品" : "编辑商品")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarLeading) { Button("取消") { dismiss() } } }
            .onAppear {
                if let product { name = product.name; barcode = product.barcode; cost = String(product.cost) }
            }
            .onChange(of: picked) { item in
                Task {
                    guard let item else { return }
                    do {
                        if let data = try await item.loadTransferable(type: Data.self), let uiImage = UIImage(data: data) { image = uiImage }
                    } catch { self.error = "读取图片失败：\(error.localizedDescription)" }
                }
            }
        }
    }

    private func save() async {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { error = "请填写商品名称"; return }
        guard let value = Double(cost), value >= 0 else { error = "请填写有效成本价"; return }
        saving = true; defer { saving = false }
        do { try await store.save(name: name, barcode: barcode, cost: value, image: image, editing: product); dismiss() }
        catch { self.error = error.localizedDescription }
    }
}

struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.scaleEffect(configuration.isPressed ? 0.96 : 1).opacity(configuration.isPressed ? 0.88 : 1)
            .animation(.spring(response: 0.24, dampingFraction: 0.62), value: configuration.isPressed)
    }
}
