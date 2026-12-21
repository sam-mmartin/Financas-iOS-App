//
//  ArquivoNaNuvem.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import Foundation

/// O arquivo compartilhado pelos aparelhos: o Dropbox no app, a memória nos testes.
nonisolated protocol ArquivoNaNuvem: Sendable {
    /// `nil` quando o arquivo ainda não existe.
    func baixar() async throws -> VersaoNaNuvem?
    
    /// Só grava se o arquivo ainda estiver na revisão informada (`nil`: se ele ainda
    /// não existir). Senão, dá `ErroDropbox.mudouNaNuvem` e não grava nada.
    func enviar(_ dados: Data, sobre revisao: String?) async throws
}

nonisolated struct VersaoNaNuvem: Equatable, Sendable {
    let dados: Data
    /// O Dropbox dá uma revisão nova a cada gravação.
    let revisao: String
}
