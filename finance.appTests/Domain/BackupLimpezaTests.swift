//
//  BackupLimpezaTests.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import Foundation
import Testing
@testable import finance_app

@Suite struct BackupLimpezaTests {
    private let deLa = UUID()
    private let daqui = UUID()
    
    private func juntar(_ local: Backup, _ nuvem: Backup) -> Juncao {
        Juncao(base: nil, local: local, nuvem: nuvem)
    }
    
    private func conta(_ id: UUID, _ nome: String = "Banco", saldo: String = "0") -> Backup.ContaSalva {
        .init(id: id, nome: nome, tipo: "corrente", saldoInicial: ValorSalvo(d(saldo)))
    }
    
    private func copia(categorias: [Backup.CategoriaSalva] = [], contas: [Backup.ContaSalva] = [],
                       despesas: [Backup.DespesaSalva] = [],
                       transferencias: [Backup.TransferenciaSalva] = []) -> Backup {
        Backup(geradaEm: dia(2026, 12, 1), categorias: categorias, contas: contas,
               despesas: despesas, transferencias: transferencias)
    }
    
    // MARK: - Repetidos
    
    @Test func categoriaCriadaNosDoisViraUmaELevaAsDespesas() {
        let feira = Backup.DespesaSalva(id: UUID(), descricao: "Feira", valor: ValorSalvo(80),
                                        data: dia(2026, 12, 5), formaPagamento: "pix", categoria: daqui)
        let juncao = juntar(copia(categorias: [.init(id: daqui, nome: " mercado", icone: "cart", orcamentoMensal: ValorSalvo(800))],
                                  despesas: [feira]),
                            copia(categorias: [.init(id: deLa, nome: "Mercado", icone: "tag")]))
        
        #expect(juncao.copia.categorias == [.init(id: deLa, nome: "Mercado", icone: "cart", orcamentoMensal: ValorSalvo(800))])
        #expect(juncao.copia.despesas.first?.categoria == deLa)
        #expect(juncao.conflitos.count == 1)
    }
    
    @Test func contasIguaisComSaldosDiferentesAvisam() {
        let juncao = juntar(copia(contas: [conta(daqui, saldo: "900")]), copia(contas: [conta(deLa, saldo: "1000")]))
        
        #expect(juncao.copia.contas == [conta(deLa, saldo: "1000")])
        #expect(juncao.conflitos.contains(.saldosDiferentes("conta “Banco”")))
    }
    
    @Test func saldoPreenchidoGanhaDoZero() {
        let juncao = juntar(copia(contas: [conta(daqui, saldo: "900")]), copia(contas: [conta(deLa)]))
        
        #expect(juncao.copia.contas == [conta(deLa, saldo: "900")])
        #expect(!juncao.conflitos.contains(.saldosDiferentes("conta “Banco”")))
    }
    
    @Test func mesmoNomeComOutroTipoSaoDuasContas() {
        var poupanca = conta(daqui)
        poupanca.tipo = "poupanca"
        
        #expect(juntar(copia(contas: [poupanca]), copia(contas: [conta(deLa)])).copia.contas.count == 2)
    }
    
    // MARK: - Órfãos
    
    /// A conta foi excluída no outro aparelho enquanto este lançava coisas nela.
    @Test func semAContaADespesaFicaEATransferenciaSai() {
        let contas = [conta(daqui), conta(deLa, "Carteira")]
        let luz = Backup.DespesaSalva(id: UUID(), descricao: "Luz", valor: ValorSalvo(120), data: dia(2026, 12, 5),
                                      formaPagamento: "pix", conta: daqui)
        let transferencia = Backup.TransferenciaSalva(id: UUID(), data: dia(2026, 12, 5), valor: ValorSalvo(50),
                                                      origem: daqui, destino: deLa, observacao: "")
        let juncao = Juncao(base: copia(contas: contas),
                            local: copia(contas: contas, despesas: [luz], transferencias: [transferencia]),
                            nuvem: copia(contas: [contas[1]]))
        
        #expect(juncao.copia.contas == [contas[1]])
        #expect(juncao.copia.despesas.map(\.descricao) == ["Luz"])
        #expect(juncao.copia.despesas.first?.conta == nil)
        #expect(juncao.copia.transferencias.isEmpty)
        #expect(juncao.conflitos == [.transferenciaSemConta("transferência de 50")])
        #expect(throws: Never.self) { try juncao.copia.validar() }
    }
    
    // MARK: - Diferença
    
    @Test func diferencaContaSoOQueMudou() {
        let categoria = Backup.CategoriaSalva(id: daqui, nome: "Mercado", icone: "cart")
        var renomeada = categoria
        renomeada.nome = "Feira"
        
        let diferenca = Backup.Diferenca(de: copia(categorias: [categoria], contas: [conta(deLa)]),
                                         para: copia(categorias: [renomeada, .init(id: UUID(), nome: "Lazer", icone: "tag")]))
        
        #expect(diferenca.texto == "1 novo, 1 alterado, 1 excluído")
        #expect(diferenca.categorias.gravar.count == 2)
        #expect(diferenca.contas.excluir == [deLa])
    }
    
    @Test func copiasIguaisNaoTemDiferenca() {
        let igual = copia(contas: [conta(daqui)])
        let diferenca = Backup.Diferenca(de: igual, para: igual)
        
        #expect(diferenca.vazia)
        #expect(diferenca.texto == nil)
    }
    
    @Test func mesGeradoEhGravadoMasNaoContaComoAlterado() {
        let antes = Backup.RecorrenciaSalva(id: UUID(), descricao: "Aluguel", valor: ValorSalvo(990), formaPagamento: "pix",
                                            diaDoMes: 5, inicio: dia(2026, 11, 5), ultimoMesGerado: dia(2026, 11, 1))
        var depois = antes
        depois.ultimoMesGerado = dia(2026, 12, 1)
        
        let diferenca = Backup.Diferenca(de: Backup(geradaEm: .now, recorrencias: [antes]),
                                         para: Backup(geradaEm: .now, recorrencias: [depois]))
        
        #expect(!diferenca.vazia)
        #expect(diferenca.texto == nil)
    }
}
