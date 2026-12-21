//
//  ArquivosTemporariosTests.swift
//  finance.app
//
//  Created by Samuel on 11/11/26.
//
import Foundation
import Testing
@testable import finance_app

@Suite struct ArquivosTemporariosTests {
    @Test func apagaSoAsExportacoesDoApp() throws {
        let pasta = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: pasta, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: pasta) }

        for nome in ["financas-backup-2026-11-11.json", "despesas-2026-11-11.csv",
                     "receitas-2026-11-11.csv", "outro.txt"] {
            try Data("x".utf8).write(to: pasta.appending(path: nome))
        }

        ArquivosTemporarios.limpar(pasta: pasta, antesDe: .distantFuture)

        let sobrou = try FileManager.default.contentsOfDirectory(atPath: pasta.path(percentEncoded: false))
        #expect(sobrou == ["outro.txt"])
    }

    @Test func exportacaoRecenteFica() throws {
        let pasta = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: pasta, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: pasta) }

        try Data("x".utf8).write(to: pasta.appending(path: "despesas-2026-11-11.csv"))

        ArquivosTemporarios.limpar(pasta: pasta)

        let sobrou = try FileManager.default.contentsOfDirectory(atPath: pasta.path(percentEncoded: false))
        #expect(sobrou == ["despesas-2026-11-11.csv"])
    }
    
    @Test func limparInboxApagaSoAsCopiasAntigas() throws {
        let pasta = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: pasta, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: pasta) }
        try Data("x".utf8).write(to: pasta.appending(path: "viagem.tmdespesas"))

        ArquivosTemporarios.limparInbox(pasta: pasta)                        // recente: fica
        #expect(try FileManager.default.contentsOfDirectory(atPath: pasta.path(percentEncoded: false)).count == 1)

        ArquivosTemporarios.limparInbox(pasta: pasta, antesDe: .distantFuture)   // antiga: sai
        #expect(try FileManager.default.contentsOfDirectory(atPath: pasta.path(percentEncoded: false)).isEmpty)
    }
    
    @Test func copiaRecemChegadaComDataAntigaFica() throws {
        let pasta = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: pasta, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: pasta) }

        let arquivo = pasta.appending(path: "viagem.tmdespesas")
        try Data("x".utf8).write(to: arquivo)
        // Como a cópia que o iOS põe na Inbox: data de modificação do original.
        try FileManager.default.setAttributes([.modificationDate: Date.now.addingTimeInterval(-3 * 86_400)],
                                              ofItemAtPath: arquivo.path(percentEncoded: false))

        ArquivosTemporarios.limparInbox(pasta: pasta)

        #expect(FileManager.default.fileExists(atPath: arquivo.path(percentEncoded: false)))
    }
    
    @Test func guardarRecebidoTiraDaInbox() throws {
        let inbox = URL.temporaryDirectory.appending(path: UUID().uuidString)
        let destino = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: inbox, withIntermediateDirectories: true)
        defer {
            try? FileManager.default.removeItem(at: inbox)
            try? FileManager.default.removeItem(at: destino)
        }

        let original = inbox.appending(path: "viagem.tmdespesas")
        try Data("x".utf8).write(to: original)

        let guardado = try ArquivosTemporarios.guardarRecebido(original, em: destino)

        #expect(!FileManager.default.fileExists(atPath: original.path(percentEncoded: false)))
        #expect(FileManager.default.fileExists(atPath: guardado.path(percentEncoded: false)))
        #expect(guardado.pathExtension == "tmdespesas")
    }
}
