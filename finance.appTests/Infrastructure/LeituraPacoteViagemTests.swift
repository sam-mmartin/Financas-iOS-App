//
//  LeituraPacoteViagemTests.swift
//  finance.app
//
//  Created by Samuel on 21/11/26.
//
import Foundation
import Testing
import ContratoViagemFinancas
@testable import finance_app

@Suite struct LeituraPacoteViagemTests {
    private func arquivo(com dados: Data) throws -> URL {
        let url = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).tmdespesas")
        try dados.write(to: url)
        return url
    }
    
    @Test func leOPacoteSemApagarOArquivo() async throws {
        let pacote = PacoteDespesasViagem(geradoEm: Date(timeIntervalSince1970: 1_800_000_000),
                                          viagem: .init(chave: 1, nome: "Floripa", rota: "SP -> Floripa"),
                                          despesas: [])
        let url = try arquivo(com: PacoteDespesasViagem.codificar(pacote))
        defer { try? FileManager.default.removeItem(at: url) }
        
        #expect(try await LeituraPacoteViagem.ler(url) == pacote)
        #expect(FileManager.default.fileExists(atPath: url.path(percentEncoded: false)))
    }
    
    @Test func arquivoQueNaoEhPacoteDaErro() async throws {
        let url = try arquivo(com: Data("{}".utf8))
        defer { try? FileManager.default.removeItem(at: url) }
        
        await #expect(throws: PacoteDespesasViagem.Erro.arquivoInvalido) {
            try await LeituraPacoteViagem.ler(url)
        }
    }
}
