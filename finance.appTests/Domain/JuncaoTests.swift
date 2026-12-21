//
//  JuncaoTests.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//


import Foundation
import Testing
@testable import finance_app

@Suite struct JuncaoTests {
    private let banco = UUID()
    private let poupanca = UUID()
    
    private func despesa(_ descricao: String, id: UUID = UUID(), valor: String = "100",
                         paga: Date? = nil) -> Backup.DespesaSalva {
        .init(id: id, descricao: descricao, valor: ValorSalvo(d(valor)), data: dia(2026, 12, 5),
              formaPagamento: "pix", dataPagamento: paga)
    }
    
    private func recorrencia(id: UUID = UUID(), valor: String = "990",
                             ultimoMes: Date? = dia(2026, 11, 1)) -> Backup.RecorrenciaSalva {
        .init(id: id, descricao: "Aluguel", valor: ValorSalvo(d(valor)), formaPagamento: "pix",
              diaDoMes: 5, inicio: dia(2026, 11, 5), fim: nil, ultimoMesGerado: ultimoMes)
    }
    
    private func copia(_ despesas: [Backup.DespesaSalva] = [],
                       recorrencias: [Backup.RecorrenciaSalva] = []) -> Backup {
        // A categoria fixa evita que um lado fique vazio, que é um caso à parte.
        Backup(geradaEm: dia(2026, 12, 1),
               categorias: [.init(id: banco, nome: "Mercado", icone: "cart")],
               contas: [.init(id: banco, nome: "Banco", tipo: "corrente", saldoInicial: ValorSalvo(0)),
                        .init(id: poupanca, nome: "Poupança", tipo: "poupanca", saldoInicial: ValorSalvo(0))],
               recorrencias: recorrencias,
               despesas: despesas)
    }
    
    // MARK: - Novos e excluídos
    
    @Test func novosDosDoisLadosEntram() {
        let juncao = Juncao(base: copia(), local: copia([despesa("Luz")]), nuvem: copia([despesa("Água")]))
        
        #expect(Set(juncao.copia.despesas.map(\.descricao)) == ["Luz", "Água"])
        #expect(juncao.conflitos.isEmpty)
    }
    
    @Test func excluidoNumLadoSaiDosDois() {
        let luz = despesa("Luz")
        
        #expect(Juncao(base: copia([luz]), local: copia(), nuvem: copia([luz])).copia.despesas.isEmpty)
        #expect(Juncao(base: copia([luz]), local: copia([luz]), nuvem: copia()).copia.despesas.isEmpty)
    }
    
    @Test func excluidoNumLadoEEditadoNoOutroFica() {
        let luz = despesa("Luz")
        let editada = despesa("Luz", id: luz.id, valor: "120")
        let juncao = Juncao(base: copia([luz]), local: copia(), nuvem: copia([editada]))
        
        #expect(juncao.copia.despesas == [editada])
        #expect(juncao.conflitos == [.excluidoEEditado("despesa “Luz”")])
    }
    
    // MARK: - Edições
    
    @Test func camposDiferentesDaMesmaDespesaSomam() {
        let luz = despesa("Luz")
        let comValorNovo = despesa("Luz", id: luz.id, valor: "120")
        let paga = despesa("Luz", id: luz.id, paga: dia(2026, 12, 6))
        let juncao = Juncao(base: copia([luz]), local: copia([comValorNovo]), nuvem: copia([paga]))
        
        #expect(juncao.copia.despesas == [despesa("Luz", id: luz.id, valor: "120", paga: dia(2026, 12, 6))])
        #expect(juncao.conflitos.isEmpty)
    }
    
    @Test func mesmoCampoNosDoisLadosFicaODesteAparelhoEAvisa() {
        let luz = despesa("Luz")
        let juncao = Juncao(base: copia([luz]),
                            local: copia([despesa("Luz", id: luz.id, valor: "120")]),
                            nuvem: copia([despesa("Luz", id: luz.id, valor: "130")]))
        
        #expect(juncao.copia.despesas.first?.valor == ValorSalvo(d("120")))
        #expect(juncao.conflitos == [.mesmoCampo("despesa “Luz”")])
    }
    
    @Test func marcarComoNaoPagaVale() {
        let paga = despesa("Luz", paga: dia(2026, 12, 6))
        let aPagar = despesa("Luz", id: paga.id)
        let juncao = Juncao(base: copia([paga]), local: copia([paga]), nuvem: copia([aPagar]))
        
        #expect(juncao.copia.despesas == [aPagar])
    }
    
    @Test func fracaoDeSegundoNaoEhEdicao() {
        let luz = despesa("Luz")
        var noBanco = luz
        noBanco.data = luz.data.addingTimeInterval(0.7)
        
        // Se a fração contasse como edição, a despesa excluída na nuvem voltaria.
        #expect(Juncao(base: copia([luz]), local: copia([noBanco]), nuvem: copia()).copia.despesas.isEmpty)
    }
    
    // MARK: - Recorrências
    
    @Test func mesmoLancamentoGeradoNosDoisFicaPagoSePagoNumDeles() {
        let id = UUID()
        let paga = despesa("Aluguel", id: id, paga: dia(2026, 12, 5))
        let aPagar = despesa("Aluguel", id: id)
        
        for (local, nuvem) in [(paga, aPagar), (aPagar, paga)] {
            let juncao = Juncao(base: copia(), local: copia([local]), nuvem: copia([nuvem]))
            #expect(juncao.copia.despesas == [paga])
            #expect(juncao.conflitos.isEmpty)
        }
    }
    
    @Test func gerarOMesNaoApagaUmaEdicaoDoOutroAparelho() {
        let antes = recorrencia()
        let editada = recorrencia(id: antes.id, valor: "1050")
        let gerada = recorrencia(id: antes.id, ultimoMes: dia(2026, 12, 1))
        let juncao = Juncao(base: copia(recorrencias: [antes]),
                            local: copia(recorrencias: [gerada]),
                            nuvem: copia(recorrencias: [editada]))
        
        #expect(juncao.copia.recorrencias == [recorrencia(id: antes.id, valor: "1050", ultimoMes: dia(2026, 12, 1))])
    }
    
    @Test func recorrenciaExcluidaNaoVoltaPorqueOOutroGerouOMes() {
        let antes = recorrencia()
        let gerada = recorrencia(id: antes.id, ultimoMes: dia(2026, 12, 1))
        let juncao = Juncao(base: copia(recorrencias: [antes]),
                            local: copia(recorrencias: [gerada]),
                            nuvem: copia())
        
        #expect(juncao.copia.recorrencias.isEmpty)
        #expect(juncao.conflitos.isEmpty)
    }
    
    // MARK: - Transferências
    
    @Test func contasDaTransferenciaVemDoMesmoLado() {
        let antes = Backup.TransferenciaSalva(id: UUID(), data: dia(2026, 12, 1), valor: ValorSalvo(d("50")),
                                              origem: banco, destino: poupanca, observacao: "")
        var invertida = antes
        invertida.origem = poupanca
        invertida.destino = banco
        var outra = antes
        outra.destino = UUID()
        
        var base = copia(), local = copia(), nuvem = copia()
        base.transferencias = [antes]
        local.transferencias = [invertida]
        nuvem.transferencias = [outra]
        
        #expect(Juncao(base: base, local: local, nuvem: nuvem).copia.transferencias == [invertida])
    }
    
    // MARK: - Lado vazio
    
    @Test func aparelhoVazioRecebeTudoSemApagarANuvem() {
        let cheia = copia([despesa("Luz")])
        let vazia = Backup(geradaEm: dia(2026, 12, 1))
        
        #expect(Juncao(base: nil, local: vazia, nuvem: cheia).copia.mesmosDados(que: cheia))
        #expect(Juncao(base: cheia, local: vazia, nuvem: cheia).copia.mesmosDados(que: cheia))
        #expect(Juncao(base: cheia, local: cheia, nuvem: vazia).copia.mesmosDados(que: cheia))
    }
    
    @Test func semMudancasNadaMuda() {
        let igual = copia([despesa("Luz")], recorrencias: [recorrencia()])
        let juncao = Juncao(base: igual, local: igual, nuvem: igual)
        
        #expect(juncao.copia.mesmosDados(que: igual))
        #expect(juncao.conflitos.isEmpty)
    }
}
