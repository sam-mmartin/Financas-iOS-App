//
//  TipoDespesasViagemTests.swift
//  finance.app
//
//  Created by Samuel on 21/11/26.
//
import Foundation
import Testing
import UniformTypeIdentifiers
import ContratoViagemFinancas
@testable import finance_app

@Suite struct TipoDespesasViagemTests {
    @Test func tipoImportadoEstaDeclarado() {
        let tipo = UTType.despesasViagem

        #expect(tipo.isDeclared)
        #expect(tipo.conforms(to: .json))
        #expect(UTType(filenameExtension: PacoteDespesasViagem.extensaoDoArquivo) == tipo)
    }

    @Test func appSeOferecePraAbrirOTipo() {
        let documentos = Bundle.main.object(forInfoDictionaryKey: "CFBundleDocumentTypes") as? [[String: Any]] ?? []
        let tipos = documentos.flatMap { $0["LSItemContentTypes"] as? [String] ?? [] }

        #expect(tipos.contains(PacoteDespesasViagem.identificadorDoTipo))
    }
    
    @Test func appDeclaraPortugues() {
        let localizacoes = Bundle.main.object(forInfoDictionaryKey: "CFBundleLocalizations") as? [String]
        #expect(localizacoes == ["pt-BR"])
    }
}
