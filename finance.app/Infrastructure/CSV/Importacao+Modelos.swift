//
//  Importacao+Modelos.swift
//  finance.app
//
//  Created by Samuel on 02/11/26.
//
import Foundation
import SwiftData

extension Importacao {
    /// Grava o lote num banco sem lançamentos nem recorrências (`ConteudoDoBanco`).
    /// Tudo ou nada e fora do desfazer, pelo `gravarEmLote`. As despesas nascem pela
    /// fábrica, com o lembrete padrão quando ainda há horário futuro para ele; só as
    /// a pagar avisam. Categorias e contas são reaproveitadas pelo nome ou criadas.
    @MainActor
    @discardableResult
    static func gravar(_ lote: Lote, em contexto: ModelContext) throws -> (despesas: Int, receitas: Int) {
        guard try ConteudoDoBanco.ler(contexto).aceitaImportacao else {
            throw Erro.bancoNaoVazio
        }
        
        try contexto.gravarEmLote {
            var categorias = try CategoriasPorNome(contexto: contexto)
            var contas = try ContasPorNome(contexto: contexto)
            
            for item in lote.despesas {
                Despesa.registrar(descricao: item.descricao,
                                  valor: item.valor,
                                  data: item.data,
                                  forma: item.formaPagamento,
                                  dataPagamento: item.dataPagamento,
                                  categoria: categorias.obter(item.categoria),
                                  conta: contas.obter(item.conta),
                                  local: item.local,
                                  em: contexto)
            }
            
            for item in lote.receitas {
                let receita = Receita(descricao: item.descricao,
                                      valor: item.valor,
                                      data: item.data,
                                      origem: item.origem,
                                      dataRecebimento: item.dataRecebimento)
                receita.conta = contas.obter(item.conta)
                contexto.insert(receita)
            }
        }
        
        return (lote.despesas.count, lote.receitas.count)
    }
}
