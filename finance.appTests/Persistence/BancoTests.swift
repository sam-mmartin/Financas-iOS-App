//
//  BancoTests.swift
//  finance.app
//
//  Created by Samuel on 02/11/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite struct BancoTests {
    @Test func abreComTodosOsModelos() throws {
        let container = try Banco.emMemoria()
        #expect(container.schema.entities.count == Banco.modelos.count)
    }

    /// Antes, uma falha aqui era um fatalError. Agora vira um erro que a tela mostra.
    /// Simula um banco danificado: um arquivo que não é SQLite no lugar do banco.
    @Test func bancoDanificadoViraErro() throws {
        let pasta = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: pasta, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: pasta) }

        let arquivo = pasta.appending(path: "danificado.store")
        try Data("isto não é um banco SQLite".utf8).write(to: arquivo)

        let configuracao = ModelConfiguration(url: arquivo, cloudKitDatabase: .none)

        #expect(throws: (any Error).self) {
            try Banco.abrir(configuracao: configuracao)
        }
    }
    
    @Test func arquivosListaSoOsQueExistemEApagarLimpaTodos() throws {
        let pasta = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: pasta, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: pasta) }

        let banco = pasta.appending(path: "teste.store")
        let configuracao = ModelConfiguration(url: banco, cloudKitDatabase: .none)
        #expect(Banco.arquivos(de: configuracao).isEmpty)

        for sufixo in ["", "-wal"] {
            try Data("x".utf8).write(to: URL(filePath: banco.path(percentEncoded: false) + sufixo))
        }
        #expect(Banco.arquivos(de: configuracao).map(\.lastPathComponent) == ["teste.store", "teste.store-wal"])

        try Banco.apagarArquivos(de: configuracao)
        #expect(Banco.arquivos(de: configuracao).isEmpty)
    }

    /// Uma falha é tentada de novo; um sucesso fica guardado.
    @Test func resolverGuardaSoOSucesso() {
        struct Falha: Error {}
        var tentativas = 0
        let abrir: () throws -> Int = {
            tentativas += 1
            return 7
        }

        let depoisDaFalha = Banco.resolver(.failure(Falha()), abrir: abrir)
        let depoisDoSucesso = Banco.resolver(depoisDaFalha, abrir: abrir)

        #expect((try? depoisDoSucesso.get()) == 7)
        #expect(tentativas == 1)
    }
    
    /// "Tentar de novo" com a causa ainda presente: cada toque abre de novo
    /// e devolve o erro novo, que é o que a tela mostra.
    @Test func resolverTentaDeNovoACadaFalha() {
        struct Falha: Error {
            let numero: Int
        }
        
        var tentativas = 0
        let abrir: () throws -> Int = {
            tentativas += 1
            throw Falha(numero: tentativas)
        }

        let primeira = Banco.resolver(.failure(Falha(numero: 0)), abrir: abrir)
        let segunda = Banco.resolver(primeira, abrir: abrir)

        #expect(tentativas == 2)
        
        guard case .failure(let erro) = segunda else {
            Issue.record("A segunda tentativa deveria falhar")
            return
        }
        
        #expect((erro as? Falha)?.numero == 2)
    }
    
    @Test func bancoCriadoSemVersaoAbreComOEsquemaAtual() throws {
        let pasta = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: pasta, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: pasta) }
        let configuracao = ModelConfiguration(url: pasta.appending(path: "antigo.store"),
                                              cloudKitDatabase: .none)

        do {    // como o app gravava antes de ter versões
            let antigo = try ModelContainer(for: Schema(EsquemaV1.models), configurations: configuracao)
            let contexto = ModelContext(antigo)
            contexto.insert(EsquemaV1.Receita(descricao: "Salário", valor: d("7300"),
                                              data: dia(2026, 11, 5)))
            try contexto.save()
        }

        let novo = try Banco.abrir(configuracao: configuracao)
        #expect(try ModelContext(novo).fetchCount(FetchDescriptor<Receita>()) == 1)
    }
    
    @Test func bancoDaVersao1MigraParaAVersao2SemPerderDados() throws {
        let pasta = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: pasta, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: pasta) }
        let configuracao = ModelConfiguration(url: pasta.appending(path: "v1.store"),
                                              cloudKitDatabase: .none)
        
        do {    // um aparelho que ainda está na versão 1
            let v1 = try ModelContainer(for: Schema(versionedSchema: EsquemaV1.self),
                                        configurations: configuracao)
            let contexto = ModelContext(v1)
            let mercado = EsquemaV1.Categoria(nome: "Mercado")
            contexto.insert(mercado)
            
            let feira = EsquemaV1.Despesa(descricao: "Feira", valor: d("80"), data: dia(2026, 11, 3))
            feira.categoria = mercado
            contexto.insert(feira)
            contexto.insert(EsquemaV1.Receita(descricao: "Salário", valor: d("7300"),
                                              data: dia(2026, 11, 5)))
            contexto.insert(EsquemaV1.Recorrencia(descricao: "Aluguel", valor: d("990"),
                                                  diaDoMes: 5, inicio: dia(2026, 11, 5)))
            try contexto.save()
        }
        
        let contexto = ModelContext(try Banco.abrir(configuracao: configuracao))
        let feira = try #require(try contexto.fetch(FetchDescriptor<Despesa>()).first)
        
        // Nada se perdeu, e os lançamentos ficaram sem conta.
        #expect(feira.descricao == "Feira")
        #expect(feira.valor == d("80"))
        #expect(feira.categoria?.nome == "Mercado")
        #expect(feira.conta == nil)
        #expect(try contexto.fetch(FetchDescriptor<Receita>()).first?.conta == nil)
        #expect(try contexto.fetch(FetchDescriptor<Recorrencia>()).first?.conta == nil)
        
        // E a conta nova funciona no banco migrado.
        let banco = Conta(nome: "Banco", tipo: .corrente, saldoInicial: d("1000"))
        contexto.insert(banco)
        feira.conta = banco
        try contexto.save()
        
        #expect(banco.despesas?.count == 1)
        #expect(banco.tipo == .corrente)
    }
}
