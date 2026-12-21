//
//  AoGravarOBanco.swift
//  finance.app
//
//  Created by Samuel on 20/12/26.
//
import SwiftUI
import SwiftData
import Combine

extension View {
    /// Roda a ação a cada gravação do banco, venha de qualquer tela. É o sinal
    /// para o que depende de dados que as consultas da tela não cobrem.
    func aoGravarOBanco(_ acao: @escaping () -> Void) -> some View {
        onReceive(NotificationCenter.default.publisher(for: ModelContext.didSave)) { _ in
            acao()
        }
    }
}
