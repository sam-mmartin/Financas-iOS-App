//
//  ContaRowView.swift
//  finance.app
//
//  Created by Samuel on 19/12/26.
//
import SwiftUI

struct ContaRowView: View {
    let conta: Conta
    /// `nil` enquanto não foi calculado ou se a leitura falhou.
    let saldo: SaldoMensalDaConta?
    
    var body: some View {
        HStack {
            Image(systemName: conta.tipo.icone)
                .frame(width: 28)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(conta.nome)
                    .lineLimit(1)
                Text(conta.tipo.nome)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            if let saldo {
                VStack(alignment: .trailing, spacing: 2) {
                    Text(saldo.atual, format: .reais)
                        .monospacedDigit()
                        .foregroundStyle(saldo.atual < 0 ? .red : .primary)
                    Text("Saldo previsto: \(saldo.previsto.formatted(.reais))")
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
            } else {
                Text("—")
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
