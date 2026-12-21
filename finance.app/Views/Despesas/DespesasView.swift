//
//  DespesasView.swift
//  finance.app
//
//  Created by Samuel on 02/11/26.
//
import SwiftUI

struct DespesasView: View {
    let mes: Mes
    @State private var filtro = FiltroDespesas()
    @State private var criandoNova = false
    
    var body: some View {
        DespesasListView(mes: mes, filtro: filtro)
            .buscaComPausa($filtro.texto, prompt: "Buscar por descrição")
            .navigationTitle("Despesas")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    MenuFiltroDespesasView(filtro: $filtro)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Nova despesa", systemImage: "plus") {
                        criandoNova = true
                    }
                }
            }
            .sheet(isPresented: $criandoNova) {
                DespesaFormView(dataInicial: mes.dataSugerida())
            }
    }
}

#Preview(traits: .dadosExemplo) {
    NavigationStack {
        DespesasView(mes: Mes())
    }
}
