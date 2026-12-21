//
//  Image+Simbolo.swift
//  finance.app
//
//  Created by Samuel on 07/11/26.
//
import SwiftUI
import UIKit

@MainActor
enum SimboloSF {
    private static var conhecidos: [String: Bool] = [:]
    
    static func existe(_ nome: String) -> Bool {
        if let sabido = conhecidos[nome] {
            return sabido
        }
        
        let existe = !nome.isEmpty && UIImage(systemName: nome) != nil
        conhecidos[nome] = existe
        
        return existe
    }
}

extension Image {
    init(simbolo nome: String, reserva: String = "tag") {
        self.init(systemName: SimboloSF.existe(nome)
                  ? nome
                  : reserva
        )
    }
}

extension Label where Title == Text, Icon == Image {
    init(_ titulo: String, simbolo: String) {
        self.init {
            Text(titulo)
        } icon: {
            Image(simbolo: simbolo)
        }
    }
}
