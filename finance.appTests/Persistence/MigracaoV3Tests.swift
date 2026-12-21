//
//  MigracaoV3Tests.swift
//  finance.app
//
//  Created by Samuel on 20/12/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite struct MigracaoV3Tests {
    @Test func bancoDaV2AbreNaV3SemPerderDados() throws {
        let pasta = FileManager.default.temporaryDirectory
            .appending(path: "MigracaoV3-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: pasta, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: pasta) }
        
        let url = pasta.appending(path: "banco.store")
        let contaID: UUID
        
        do {
            let v2 = try ModelContainer(for: Schema(versionedSchema: EsquemaV2.self),
                                        configurations: ModelConfiguration(url: url))
            let conta = Conta(nome: "Banco", tipo: .corrente, saldoInicial: d("1000"))
            v2.mainContext.insert(conta)
            Despesa.registrar(descricao: "Luz", valor: d("120"), data: dia(2026, 11, 3), forma: .boleto,
                              dataPagamento: dia(2026, 11, 3), conta: conta, em: v2.mainContext)
            try v2.mainContext.save()
            contaID = conta.id
        }
        
        let v3 = try ModelContainer(for: Schema(versionedSchema: EsquemaV3.self),
                                    migrationPlan: PlanoDeMigracao.self,
                                    configurations: ModelConfiguration(url: url))
        let contexto = v3.mainContext
        
        let contas = try contexto.fetch(FetchDescriptor<Conta>())
        let despesas = try contexto.fetch(FetchDescriptor<Despesa>())
        
        #expect(contas.map(\.id) == [contaID])
        #expect(contas.first?.saldoInicial == d("1000"))
        #expect(despesas.map(\.descricao) == ["Luz"])
        #expect(despesas.first?.conta?.id == contaID)
        #expect(try contexto.fetch(FetchDescriptor<Transferencia>()).isEmpty)
    }
    
    @Test func bancoAtualGuardaTransferencias() throws {
        let container = try Banco.emMemoria()
        let contexto = container.mainContext
        let banco = Conta(nome: "Banco", tipo: .corrente)
        let poupanca = Conta(nome: "Poupança", tipo: .poupanca)
        contexto.insert(banco)
        contexto.insert(poupanca)
        contexto.insert(Transferencia(data: dia(2026, 11, 10), valor: d("500"),
                                      origemID: banco.id, destinoID: poupanca.id))
        try contexto.save()
        
        let salva = try #require(try contexto.fetch(FetchDescriptor<Transferencia>()).first)
        
        #expect(salva.valor == d("500"))
        #expect(salva.sentido(para: banco) == .saida)
        #expect(salva.sentido(para: poupanca) == .entrada)
        #expect(salva.sentido(para: Conta(nome: "Outra", tipo: .carteira)) == nil)
    }
}
