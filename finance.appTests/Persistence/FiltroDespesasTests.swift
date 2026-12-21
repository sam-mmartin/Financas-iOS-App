//
//  FiltroDespesasTests.swift
//  finance.app
//
//  Created by Samuel on 02/11/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite struct FiltroDespesasTests {
    let container: ModelContainer
    let marco = Mes(contendo: dia(2026, 3, 15), calendario: calendarioSaoPaulo())

    init() throws {
        container = try Banco.emMemoria()
        let contexto = container.mainContext
        let mercado = Categoria(nome: "Mercado")
        contexto.insert(mercado)
        
        contexto.insert(Despesa(descricao: "Mercado Extra", valor: d("230.50"),
                                data: dia(2026, 3, 2), formaPagamento: .debito,
                                dataPagamento: dia(2026, 3, 2),
                               categoria: mercado))
        contexto.insert(Despesa(descricao: "Farmácia", valor: d("45"),
                                data: dia(2026, 3, 10), formaPagamento: .pix))
        contexto.insert(Despesa(descricao: "Mercadinho", valor: d("12"),
                                data: dia(2026, 3, 31, hora: 23, minuto: 30),
                                formaPagamento: .pix,
                               categoria: mercado))
        contexto.insert(Despesa(descricao: "Mercado", valor: d("99"),
                                data: dia(2026, 4, 1), formaPagamento: .pix))   // outro mês
        
        try contexto.save()
    }

    private func descricoes(_ filtro: FiltroDespesas) throws -> Set<String> {
        let descritor = FetchDescriptor(predicate: filtro.predicado(mes: marco))
        return Set(try container.mainContext.fetch(descritor).map(\.descricao))
    }

    @Test func semFiltroTrazSoOMes() throws {
        #expect(try descricoes(FiltroDespesas()) == ["Mercado Extra", "Farmácia", "Mercadinho"])
    }

    @Test(arguments: ["merc", "MERC", "  merc  "])
    func buscaIgnoraCaixaEEspacos(texto: String) throws {
        #expect(try descricoes(FiltroDespesas(texto: texto)) == ["Mercado Extra", "Mercadinho"])
    }

    @Test func buscaIgnoraAcento() throws {
        #expect(try descricoes(FiltroDespesas(texto: "farmacia")) == ["Farmácia"])
    }

    @Test func filtraPorStatus() throws {
        #expect(try descricoes(FiltroDespesas(status: .pagas)) == ["Mercado Extra"])
        #expect(try descricoes(FiltroDespesas(status: .aPagar)) == ["Farmácia", "Mercadinho"])
    }

    @Test func filtraPorForma() throws {
        #expect(try descricoes(FiltroDespesas(forma: .pix)) == ["Farmácia", "Mercadinho"])
    }

    @Test func combinaTudo() throws {
        let filtro = FiltroDespesas(texto: "merc", status: .aPagar, forma: .pix)
        #expect(try descricoes(filtro) == ["Mercadinho"])
    }

    @Test func limparFiltrosMantemABusca() {
        var filtro = FiltroDespesas(texto: "merc", status: .pagas, forma: .pix)
        #expect(filtro.temFiltros)
        filtro.limparFiltros()
        #expect(!filtro.temFiltros)
        #expect(filtro.texto == "merc")
    }
    
    @Test func filtraPorCategoria() throws {
        let mercado = try #require(try container.mainContext.fetch(FetchDescriptor<Categoria>()).first)
        #expect(try descricoes(FiltroDespesas(categoria: .categoria(mercado.persistentModelID)))
                == ["Mercado Extra", "Mercadinho"])
        #expect(try descricoes(FiltroDespesas(categoria: .semCategoria)) == ["Farmácia"])
    }
    
    @Test func categoriaExcluidaSaiDoFiltro() throws {
        let mercado = try #require(try container.mainContext.fetch(FetchDescriptor<Categoria>()).first)
        let id = mercado.persistentModelID
        var filtro = FiltroDespesas(status: .pagas, categoria: .categoria(id))
        
        filtro.conferirCategoria(existentes: [id])
        #expect(filtro.categoria == .categoria(id))
        
        filtro.conferirCategoria(existentes: [])
        #expect(filtro.categoria == .todas)
        #expect(filtro.status == .pagas)              // os outros filtros ficam
    }
}
