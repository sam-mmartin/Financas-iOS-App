//
//  LinhaDistribuicaoView.swift
//  finance.app
//
//  Created by Samuel on 02/11/26.
//
import SwiftUI

struct LinhaDistribuicaoView<Opcao: OpcaoExibivel & Hashable & CaseIterable>: View {
    let item: Distribuicao<Opcao>.Item
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            LabeledContent {
                Text(item.valor, format: .reais)
            } label: {
                Label(item.opcao)
            }
            
            HStack {
                ProgressView(value: item.fracao)
                Text(item.fracao, format: .percent.precision(.fractionLength(0)))
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
