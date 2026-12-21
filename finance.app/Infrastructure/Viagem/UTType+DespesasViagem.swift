//
//  UTType+DespesasViagem.swift
//  finance.app
//
//  Created by Samuel on 21/11/26.
//
import UniformTypeIdentifiers
import ContratoViagemFinancas

extension UTType {
    nonisolated static let despesasViagem = UTType(importedAs: PacoteDespesasViagem.identificadorDoTipo)
}
