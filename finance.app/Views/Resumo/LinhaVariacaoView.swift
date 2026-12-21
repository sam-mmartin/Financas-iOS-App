//
//  LinhaVariacaoView.swift
//  finance.app
//
//  Created by Samuel on 09/11/26.
//
import SwiftUI

/// Uma linha da comparação: o título com o valor do mês anterior embaixo; a diferença
/// em reais e em percentual à direita. Verde quando a mudança é boa: subir, para
/// receitas e saldo; cair, para despesas.
struct LinhaVariacaoView: View {
    let titulo: String
    let variacao: Variacao
    let subirEhBom: Bool
    
    private var cor: Color {
        if variacao.diferenca == 0 {
            return .secondary
        }
        
        return (variacao.diferenca > 0) == subirEhBom ? .green : .red
    }
    
    private var seta: String {
        switch variacao.diferenca {
        case ..<0: "arrow.down"
        case 0: "equal"
        default: "arrow.up"
        }
    }
    
    var body: some View {
        LabeledContent {
            VStack(alignment: .trailing, spacing: 2) {
                Label {
                    Text(variacao.diferenca,
                         format: .reais.sign(strategy: .always()))
                } icon: {
                    Image(systemName: seta)
                }
                .labelStyle(.titleAndIcon)
                .foregroundStyle(cor)
                
                if let percentual = variacao.percentual {
                    Text(percentual,
                         format: .percent.precision(.fractionLength(0)).sign(strategy: .always(includingZero: false)))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            }
            .monospacedDigit()
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(titulo)
                Text("antes: \(variacao.anterior.formatted(.reais))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
