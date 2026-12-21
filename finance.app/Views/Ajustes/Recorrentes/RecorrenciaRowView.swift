//
//  RecorrenciaRowView.swift
//  finance.app
//
//  Created by Samuel on 05/11/26.
//
import SwiftUI

struct RecorrenciaRowView: View {
    let recorrencia: Recorrencia
    
    private var situacao: AgendaRecorrencia.Situacao {
        recorrencia.situacao()
    }
    
    private var detalhe: String {
        switch situacao {
        case .semPrazo:
            "Todo dia \(recorrencia.diaDoMes) • sem prazo"
        case .ate(let fim):
            "Todo dia \(recorrencia.diaDoMes) • até \(fim.formatted(.dateTime.month(.abbreviated).year()))"
        case .encerrada:
            "Encerrada"
        }
    }
    
    var body: some View {
        HStack {
            Image(simbolo: recorrencia.categoria?.icone ?? "arrow.triangle.2.circlepath")
                .frame(width: 28)
                .foregroundStyle(.secondary)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(recorrencia.descricao)
                    .lineLimit(1)
                Text(detalhe)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            Text(recorrencia.valor, format: .reais)
                .monospacedDigit()
                .foregroundStyle(situacao == .encerrada ? .secondary : .primary)
        }
    }
}
