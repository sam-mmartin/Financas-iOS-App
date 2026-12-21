//
//  Label+Opcao.swift
//  finance.app
//
//  Created by Samuel on 02/11/26.
//
import SwiftUI

extension Label where Title == Text, Icon == Image {
    init(_ opcao: some OpcaoExibivel) {
        self.init(opcao.nome, systemImage: opcao.icone)
    }
}
