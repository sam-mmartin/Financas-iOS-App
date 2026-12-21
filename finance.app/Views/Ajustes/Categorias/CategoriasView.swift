//
//  CategoriasView.swift
//  finance.app
//
//  Created by Samuel on 03/11/26.
//
import SwiftUI
import SwiftData

struct CategoriasView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Categoria.nome) private var categorias: [Categoria]
    
    @State private var criandoNova = false
    @State private var emEdicao: Categoria?
    
    var body: some View {
        List {
            ForEach(categorias) { categoria in
                Button {
                    emEdicao = categoria
                } label: {
                    CategoriaRowView(categoria: categoria)
                }
                .foregroundStyle(.primary)
                .linhaClicavel()
            }
        }
        .overlay {
            if categorias.isEmpty {
                ContentUnavailableView {
                    Label("Nenhuma categoria", systemImage: "tag")
                } description: {
                    Text("Crie as suas ou comece pelas sugeridas.")
                } actions: {
                    Button("Usar categorias sugeridas", action: criarSugeridas)
                        .buttonStyle(.borderedProminent)
                }
            }
        }
        .navigationTitle("Categorias")
        .toolbar {
            Button("Nova categoria", systemImage: "plus") {
                criandoNova = true
            }
        }
        .sheet(isPresented: $criandoNova) {
            CategoriaFormView()
        }
        .sheet(item: $emEdicao) {
            CategoriaFormView(categoria: $0)
        }
    }
    
    private func criarSugeridas() {
        for sugerida in OpcoesCategoria.sugeridas {
            context.insert(Categoria(nome: sugerida.nome,
                                     icone: sugerida.icone))
        }
        
        context.salvarAgora()
    }
}

#Preview(traits: .dadosExemplo) {
    NavigationStack {
        CategoriasView()
    }
}
