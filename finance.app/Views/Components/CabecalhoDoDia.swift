//
//  CabecalhoDoDia.swift
//  finance.app
//
//  Created by Samuel on 09/11/26.
//
import SwiftUI

/// Título do dia à esquerda, total do dia à direita.
struct CabecalhoDoDia: View {
    let dia: Date
    let total: Decimal
    
    var body: some View {
        HStack {
            Text(SecoesPorDia.titulo(dia))
            Spacer()
            Text(total, format: .reais)
                .monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }
}
