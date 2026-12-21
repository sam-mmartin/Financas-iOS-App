//
//  SeloStatusView.swift
//  finance.app
//
//  Created by Samuel on 03/11/26.
//
import SwiftUI

struct SeloStatusView: View {
    let texto: String
    let concluido: Bool
    
    var body: some View {
        Text(texto)
            .font(.caption.bold())
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background((concluido ? Color.green : Color.orange)
                .opacity(0.15), in: .capsule)
            .foregroundStyle(concluido ? Color.green : Color.orange)
    }
}
