//
//  SoNoIOS.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
#if os(macOS)
import SwiftUI

/// Ajustes de tela que só existem no iOS. No Mac eles não fazem nada, e assim os
/// formulários são os mesmos nos dois apps, sem `#if` espalhado por eles.
enum TecladoDoIOS {
    case decimalPad
}

enum TituloDoIOS {
    case inline
}

enum MaiusculasDoIOS {
    case never
}

extension View {
    func keyboardType(_ teclado: TecladoDoIOS) -> some View {
        self
    }
    
    func navigationBarTitleDisplayMode(_ modo: TituloDoIOS) -> some View {
        self
    }
    
    func textInputAutocapitalization(_ maiusculas: MaiusculasDoIOS) -> some View {
        self
    }
}

extension ToolbarItemPlacement {
    static var topBarTrailing: ToolbarItemPlacement {
        .primaryAction
    }
}
#endif
