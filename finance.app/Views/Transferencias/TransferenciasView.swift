//
//  TransferenciasView.swift
//  finance.app
//
//  Created by Samuel on 20/12/26.
//
import SwiftUI
import SwiftData

struct TransferenciasView: View {
    let mes: Mes
    
    @Query private var contas: [Conta]
    @State private var criandoNova = false
    
    var body: some View {
        TransferenciasListView(mes: mes)
            .navigationTitle("Transferências")
            .toolbar {
                Button("Nova transferência", systemImage: "plus") {
                    criandoNova = true
                }
                .disabled(contas.count < 2)
            }
            .sheet(isPresented: $criandoNova) {
                // Num mês futuro, a data sugerida seria futura: fica hoje.
                TransferenciaFormView(dataInicial: min(mes.dataSugerida(), .now))
            }
    }
}
