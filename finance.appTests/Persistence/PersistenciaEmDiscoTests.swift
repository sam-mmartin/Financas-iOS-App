//
//  PersistenciaEmDiscoTests.swift
//  finance.app
//
//  Created by Samuel on 11/11/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite final class PersistenciaEmDiscoTests {
    private let pasta: URL
    private let arquivo: URL
    private let calendario = calendarioSaoPaulo()
    
    init() throws {
        pasta = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: pasta, withIntermediateDirectories: true)
        arquivo = pasta.appending(path: "disco.store")
    }
    
    deinit {
        try? FileManager.default.removeItem(at: pasta)
    }
    
    private func abrir() throws -> ModelContainer {
        try Banco.abrir(configuracao: ModelConfiguration(url: arquivo, cloudKitDatabase: .none))
    }
    
    private func gravar(_ montar: (ModelContext) throws -> Void) throws {
        let contexto = ModelContext(try abrir())
        try montar(contexto)
        try contexto.save()
    }
    
    /// Outro container: devolve só valores, nunca os modelos.
    private func reler<Valor>(_ ler: (ModelContext) throws -> Valor) throws -> Valor {
        try ler(ModelContext(try abrir()))
    }
    
    @Test(arguments: ["0.01", "0.1", "19.99", "230.50", "1234567.89", "-150.75"])
    func valorVoltaExato(texto: String) throws {
        let valor = d(texto)
        try gravar {
            $0.insert(Despesa(descricao: "x", valor: valor, data: dia(2026, 11, 10), formaPagamento: .pix))
        }
        #expect(try reler { try $0.fetch(FetchDescriptor<Despesa>()).map(\.valor) } == [valor])
    }
    
    @Test func somaDosValoresRelidosContinuaExata() throws {
        try gravar { contexto in
            for _ in 1...3 {
                contexto.insert(Despesa(descricao: "x", valor: d("0.1"), data: dia(2026, 11, 10), formaPagamento: .pix))
            }
        }
        let soma = try reler {
            try $0.fetch(FetchDescriptor<Despesa>()).reduce(Decimal.zero) { $0 + $1.valor }
        }
        #expect(soma == d("0.3"))
    }
    
    @Test func outrosCamposDeDinheiroVoltamExatos() throws {
        try gravar { contexto in
            contexto.insert(Receita(descricao: "Salário", valor: d("7300.01"), data: dia(2026, 11, 5), origem: .salario))
            contexto.insert(Categoria(nome: "Mercado", orcamentoMensal: d("800.10")))
            contexto.insert(Recorrencia(descricao: "Aluguel", valor: d("990.99"), formaPagamento: .pix,
                                        diaDoMes: 5, inicio: dia(2026, 11, 5)))
        }
        
        let relidos = try reler { contexto in
            (receitas: try contexto.fetch(FetchDescriptor<Receita>()).map(\.valor),
             orcamentos: try contexto.fetch(FetchDescriptor<Categoria>()).map(\.orcamentoMensal),
             recorrencias: try contexto.fetch(FetchDescriptor<Recorrencia>()).map(\.valor))
        }
        
        #expect(relidos.receitas == [d("7300.01")])
        #expect(relidos.orcamentos == [d("800.10")])
        #expect(relidos.recorrencias == [d("990.99")])
    }
    
    @Test func dataComMilissegundosVoltaIgual() throws {
        let data = Date(timeIntervalSince1970: 1_800_000_000.123)
        try gravar {
            $0.insert(Despesa(descricao: "x", valor: 1, data: data, formaPagamento: .pix))
        }
        #expect(try reler { try $0.fetch(FetchDescriptor<Despesa>()).map(\.data) } == [data])
    }
    
    /// A opção do lembrete é deduzida por igualdade exata.
    @Test func lembreteContinuaReconhecidoDepoisDeRelido() throws {
        try gravar { contexto in
            _ = Despesa.registrar(descricao: "Aluguel", valor: d("990"), data: dia(2026, 12, 5), forma: .pix,
                                  em: contexto, agora: dia(2026, 11, 10), calendario: calendario)
        }
        let opcoes = try reler { contexto in
            try contexto.fetch(FetchDescriptor<Despesa>()).map {
                Lembretes.opcao(de: $0.lembrete, vencimento: $0.data, calendario: calendario)
            }
        }
        #expect(opcoes == [.umDiaAntes])
    }
    
    @Test func mesGeradoEPrazoVoltamNoMesmoMes() throws {
        let novembro = Mes(contendo: dia(2026, 11, 10), calendario: calendario)
        let fim = AgendaRecorrencia.fim(inicio: dia(2026, 11, 5), totalDeLancamentos: 3, calendario: calendario)
        
        try gravar { contexto in
            let aluguel = Recorrencia(descricao: "Aluguel", valor: d("990"), formaPagamento: .pix,
                                      diaDoMes: 5, inicio: dia(2026, 11, 5))
            aluguel.ultimoMesGerado = novembro.referencia
            aluguel.fim = fim
            contexto.insert(aluguel)
        }
        
        let relida = try reler { contexto in
            try contexto.fetch(FetchDescriptor<Recorrencia>()).map { ($0.ultimoMesGerado, $0.fim) }
        }
        #expect(relida.count == 1)
        #expect(relida.first?.0 == novembro.referencia)
        #expect(relida.first?.1 == fim)
    }
    
    @Test func localVoltaComAsMesmasCoordenadas() throws {
        let local = Local(latitude: -23.550520, longitude: -46.633308, nome: "Sé")
        try gravar { contexto in
            let despesa = Despesa(descricao: "Café", valor: d("8"), data: dia(2026, 11, 10), formaPagamento: .pix)
            despesa.local = local
            contexto.insert(despesa)
        }
        #expect(try reler { try $0.fetch(FetchDescriptor<Despesa>()).map(\.local) } == [local])
    }
}
