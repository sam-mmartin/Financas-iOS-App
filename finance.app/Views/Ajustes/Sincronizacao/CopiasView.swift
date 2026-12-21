//
//  CopiasView.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import SwiftData
import SwiftUI

/// As cópias feitas antes de cada sincronização, para voltar atrás.
struct CopiasView: View {
    @Environment(\.modelContext) private var context
    
    @State private var copias: [CopiasDeSeguranca.Copia] = []
    @State private var escolhida: CopiasDeSeguranca.Copia?
    @State private var restaurando = false
    @State private var aviso: String?
    
    private let painel = PainelDaSincronizacao.doApp
    
    var body: some View {
        ListaAgrupada {
            if !copias.isEmpty {
                Section {
                    ForEach(copias) { copia in
                        Button {
                            escolhida = copia
                        } label: {
                            Label(Self.titulo(copia), systemImage: "clock.arrow.circlepath")
                        }
                        .foregroundStyle(.primary)
                        .linhaClicavel()
                        .disabled(restaurando)
                    }
                } footer: {
                    Text("O app guarda uma cópia sempre que vai receber mudanças do outro aparelho. As \(copias.count) mais recentes ficam só neste aparelho.")
                }
            }
        }
        .overlay {
            if copias.isEmpty {
                ContentUnavailableView("Nenhuma cópia ainda",
                                       systemImage: "clock.arrow.circlepath",
                                       description: Text("O app guarda uma cópia sempre que vai receber mudanças do outro aparelho."))
            }
        }
        .navigationTitle("Cópias de segurança")
        .onAppear(perform: atualizar)
        .confirmationDialog("Restaurar esta cópia?",
                            isPresented: Binding(get: { escolhida != nil },
                                                 set: { if !$0 { escolhida = nil } }),
                            titleVisibility: .visible,
                            presenting: escolhida) { copia in
            Button("Restaurar", role: .destructive) {
                restaurar(copia)
            }
        } message: { copia in
            Text("Os dados voltam a ser os de \(Self.titulo(copia)). O que foi lançado depois sai dos dois aparelhos. O estado de agora também é guardado como cópia.")
        }
        .alert("Cópias de segurança",
               isPresented: Binding(get: { aviso != nil },
                                    set: { if !$0 { aviso = nil } }),
               presenting: aviso) { _ in
            Button("OK") {}
        } message: { aviso in
            Text(aviso)
        }
    }
    
    private static func titulo(_ copia: CopiasDeSeguranca.Copia) -> String {
        copia.data.formatted(.dateTime.day().month(.wide).hour().minute())
    }
    
    private func atualizar() {
        copias = painel.copias()
    }
    
    private func restaurar(_ copia: CopiasDeSeguranca.Copia) {
        restaurando = true
        
        Task {
            defer { restaurando = false }
            
            do {
                let mudou = try await painel.restaurar(copia, em: context)
                aviso = mudou.map { "Cópia restaurada: \($0)." } ?? "Os dados já estavam iguais aos desta cópia."
            } catch {
                aviso = "Não foi possível restaurar. \(error.localizedDescription)"
            }
            
            atualizar()
        }
    }
}

#Preview(traits: .dadosExemplo) {
    NavigationStack {
        CopiasView()
    }
}
