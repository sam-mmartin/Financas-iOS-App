//
//  ArquivosDaSincronizacaoTests.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import Foundation
import Testing
@testable import finance_app

@Suite final class ArquivosDaSincronizacaoTests {
    private let pasta = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
    
    deinit {
        try? FileManager.default.removeItem(at: pasta)
    }
    
    private func copia(_ descricao: String) -> Backup {
        Backup(geradaEm: dia(2026, 12, 1),
               receitas: [.init(id: UUID(), descricao: descricao, valor: ValorSalvo(10),
                                data: dia(2026, 12, 5), origem: "outra")])
    }
    
    // MARK: - Base
    
    @Test func baseIdaEVolta() throws {
        let base = BaseDaSincronizacao(pasta: pasta)
        #expect(base.ler() == nil)
        
        let primeira = copia("A"), segunda = copia("B")
        try base.gravar(primeira)
        #expect(base.ler() == primeira)
        
        try base.gravar(segunda)
        #expect(base.ler() == segunda)
        
        try base.apagar()
        try base.apagar()                       // de novo, sem erro
        #expect(base.ler() == nil)
    }
    
    @Test func baseEstragadaContaComoSemBase() throws {
        let base = BaseDaSincronizacao(pasta: pasta)
        try base.gravar(copia("A"))
        try Data("estragado".utf8).write(to: base.arquivo)
        
        #expect(base.ler() == nil)
    }
    
    // MARK: - Cópias de segurança
    
    @Test func guardaSoAsMaisRecentes() throws {
        let copias = CopiasDeSeguranca(pasta: pasta, quantas: 2)
        let fuso = try #require(TimeZone(identifier: "America/Sao_Paulo"))
        
        for numero in [9, 10, 11] {
            try copias.guardar(copia("dia \(numero)"), agora: dia(2026, 12, numero, hora: 8, minuto: 5), fuso: fuso)
        }
        
        #expect(copias.listar().map(\.lastPathComponent) == ["antes-de-sincronizar-2026-12-11-080500.json",
                                                             "antes-de-sincronizar-2026-12-10-080500.json"])
    }
    
    @Test func copiaDeSegurancaEhUmBackupComum() throws {
        let original = copia("A")
        let arquivo = try CopiasDeSeguranca(pasta: pasta).guardar(original)
        
        #expect(try Backup.decodificar(Data(contentsOf: arquivo)) == original)
    }
    
    @Test func naoMexeEmOutrosArquivosDaPasta() throws {
        try FileManager.default.createDirectory(at: pasta, withIntermediateDirectories: true)
        let outro = pasta.appending(path: "outro.json")
        try Data("x".utf8).write(to: outro)
        
        let copias = CopiasDeSeguranca(pasta: pasta, quantas: 1)
        try copias.guardar(copia("A"), agora: dia(2026, 12, 1))
        try copias.guardar(copia("B"), agora: dia(2026, 12, 2))
        
        #expect(copias.listar().count == 1)
        #expect(FileManager.default.fileExists(atPath: outro.path(percentEncoded: false)))
    }
}
