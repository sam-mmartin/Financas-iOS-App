//
//  CofreDeSegredos.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import Foundation

/// Onde os segredos ficam: o `Chaveiro` no app, a memória nos testes.
nonisolated protocol CofreDeSegredos: Sendable {
    func ler(_ item: Chaveiro.Item) throws -> Data?
    func guardar(_ dados: Data, em item: Chaveiro.Item) throws
    func apagar(_ item: Chaveiro.Item) throws
}

nonisolated extension Chaveiro: CofreDeSegredos {}
