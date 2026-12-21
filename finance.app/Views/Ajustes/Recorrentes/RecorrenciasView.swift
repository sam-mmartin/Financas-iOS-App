//
//  RecorrenciasView.swift
//  finance.app
//
//  Created by Samuel on 05/11/26.
//
import SwiftUI
import SwiftData

struct RecorrenciasView: View {
    @Query(sort: \Recorrencia.descricao) private var recorrencias: [Recorrencia]
    
    @State private var criandoNova = false
    @State private var emEdicao: Recorrencia?
    
    var body: some View {
        List {
            ForEach(recorrencias) { recorrencia in
                Button {
                    emEdicao = recorrencia
                } label: {
                    RecorrenciaRowView(recorrencia: recorrencia)
                }
                .foregroundStyle(.primary)
                .linhaClicavel()
            }
        }
        .overlay {
            if recorrencias.isEmpty {
                ContentUnavailableView("Nenhuma despesa recorrente",
                systemImage: "arrow.triangle.2.circlepath",
                description: Text("Cadastre uma vez e o lançamento entra todo mês."))
            }
        }
        .navigationTitle("Despesas recorrentes")
        .toolbar {
            Button("Nova recorrência", systemImage: "plus") {
                criandoNova = true
            }
        }
        .sheet(isPresented: $criandoNova) {
            RecorrenciaFormView()
        }
        .sheet(item: $emEdicao) {
            RecorrenciaFormView(recorrencia: $0)
        }
    }
}

#Preview(traits: .dadosExemplo) {
    NavigationStack {
        RecorrenciasView()
    }
}
