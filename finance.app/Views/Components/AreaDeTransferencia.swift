//
//  AreaDeTransferencia.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
#if os(iOS)
import UIKit
#else
import AppKit
#endif

enum AreaDeTransferencia {
    static func copiar(_ texto: String) {
        #if os(iOS)
        UIPasteboard.general.string = texto
        #else
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(texto, forType: .string)
        #endif
    }
}
