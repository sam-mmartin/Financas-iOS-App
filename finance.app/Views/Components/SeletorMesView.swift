//
//  SeletorMesView.swift
//  finance.app
//
//  Created by Samuel on 02/11/26.
//
import SwiftUI

struct SeletorMesView: View {
    @Binding var mes: Mes
    
    var body: some View {
        HStack(spacing: 4) {
            Button("Mês anterior", systemImage: "chevron.left") {
                mes = mes.anterior
            }
            
            Button {
                mes = Mes()
            } label: {
                Text(mes.inicio, format: .dateTime.month(.wide).year())
                    .font(.headline)
                    .frame(minWidth: 160)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Volta para o mês atual")
            
            Button("Próximo mês", systemImage: "chevron.right") {
                mes = mes.seguinte
            }
        }
        .labelStyle(.iconOnly)
    }
}

extension View {
    func seletorDeMes(_ mes: Binding<Mes>) -> some View {
        self.navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    SeletorMesView(mes: mes)
                }
            }
    }
}
