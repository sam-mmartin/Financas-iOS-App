//
//  CoresGrafico.swift
//  finance.app
//
//  Created by Samuel on 09/11/26.
//
import SwiftUI
#if os(iOS)
import UIKit
#else
import AppKit
#endif

/// Cores das séries dos gráficos, conferidas com o validador de paleta (luminosidade,
/// croma, separação para daltonismo e contraste com o fundo), com um tom para cada modo.
/// Sem verde e vermelho: no app essas cores significam estado (pago, acima do orçamento).
enum CoresGrafico {
    static let receitas = cor(claro: 0x0088A3, escuro: 0x1FA2B8)
    static let despesas = cor(claro: 0x5856D6, escuro: 0x6E6CF0)
    
    #if os(iOS)
    private static func cor(claro: UInt32, escuro: UInt32) -> Color {
        Color(UIColor { tracos in
            let hex = tracos.userInterfaceStyle == .dark ? escuro : claro
            
            return UIColor(red: CGFloat((hex >> 16) & 0xFF) / 255,
                           green: CGFloat((hex >> 8) & 0xFF) / 255,
                           blue: CGFloat(hex & 0xFF) / 255,
                           alpha: 1)
        })
    }
    #else
    /// `nonisolated`: o sistema pode pedir a cor fora do main thread, ao desenhar.
    nonisolated private static func cor(claro: UInt32, escuro: UInt32) -> Color {
        Color(nsColor: NSColor(name: nil) { aparencia in
            let modoEscuro = aparencia.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            let hex = modoEscuro ? escuro : claro
            
            return NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
                           green: CGFloat((hex >> 8) & 0xFF) / 255,
                           blue: CGFloat(hex & 0xFF) / 255,
                           alpha: 1)
        })
    }
    #endif
}
