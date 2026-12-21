//
//  ReceitasView.swift
//  finance.app
//
//  Created by Samuel on 02/11/26.
//
import SwiftUI

struct ReceitasView: View {
    let mes: Mes
    @State private var busca = ""
    @State private var criandoNova = false
    
    var body: some View {
        ReceitasListView(mes: mes, busca: busca)
            .buscaComPausa($busca, prompt: "Buscar por descrição")
            .navigationTitle("Receitas")
            .toolbar {
                Button("Nova receita", systemImage: "plus") {
                    criandoNova = true
                }
            }
            .sheet(isPresented: $criandoNova) {
                ReceitaFormView(dataInicial: mes.dataSugerida())
            }
    }
}

#Preview(traits: .dadosExemplo) {
    NavigationStack {
        ReceitasView(mes: Mes())
    }
}
