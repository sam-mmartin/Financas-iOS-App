//
//  TransferenciaRowView.swift
//  finance.app
//
//  Created by Samuel on 20/12/26.
//
import SwiftUI

struct TransferenciaRowView: View {
    let transferencia: Transferencia
    let origem: String
    let destino: String
    
    var body: some View {
        HStack {
            Image(systemName: "arrow.left.arrow.right")
                .frame(width: 28)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            
            VStack(alignment: .leading, spacing: 2) {
                Text("\(origem) → \(destino)")
                    .lineLimit(1)
                    .accessibilityLabel("De \(origem) para \(destino)")
                
                if !transferencia.observacao.isEmpty {
                    Text(transferencia.observacao)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            
            Spacer()
            
            Text(transferencia.valor, format: .reais)
                .monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }
    
    /// Os nomes das duas contas como os seletores mostram: com o tipo quando
    /// outra conta tem o mesmo nome.
    static func nomes(de transferencia: Transferencia, em contas: [Conta]) -> (origem: String, destino: String) {
        func nome(_ id: UUID) -> String {
            contas.first { $0.id == id }.map { PickerConta.rotulo($0, em: contas) } ?? "Conta excluída"
        }
        
        return (nome(transferencia.origemID), nome(transferencia.destinoID))
    }
}
