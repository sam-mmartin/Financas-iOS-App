//
//  GeracaoRecorrente.swift
//  finance.app
//
//  Created by Samuel on 05/11/26.
//
import Foundation
import SwiftData

enum GeracaoRecorrente {
    /// Pelo `gravarEmLote`: uma falha agora reverte tudo, inclusive o `ultimoMesGerado`.
    ///
    /// - Parameter alvo: recorrência recém-criada cujos lançamentos de meses anteriores
    ///   ao atual já nascem pagos, na própria data e sem lembrete. O do mês atual e os
    ///   das outras recorrências seguem a regra de sempre: nascem a pagar.
    @MainActor
    @discardableResult
    static func gerarPendentes(em contexto: ModelContext,
                               pagasAntesDoMesAtual alvo: Recorrencia? = nil,
                               hoje: Date = .now,
                               calendario: Calendar = .current) throws -> Int {
        try contexto.gravarEmLote {
            let recorrencias = try contexto.fetch(FetchDescriptor<Recorrencia>())
            let maisAntigo = AgendaRecorrencia.inicioMaisAntigo(hoje: hoje, calendario: calendario)
            let mesAtual = Mes(contendo: hoje, calendario: calendario)
            // Lido depois do save do lote: o id já é o definitivo.
            let idAlvo = alvo?.persistentModelID
            var criados = 0
            
            for recorrencia in recorrencias {
                let meses = AgendaRecorrencia
                    .mesesPendentes(inicio: max(recorrencia.inicio, maisAntigo),
                                    fim: recorrencia.fim,
                                    ultimoGerado: recorrencia.ultimoMesGerado,
                                    hoje: hoje,
                                    calendario: calendario)
                let pagarAnteriores = recorrencia.persistentModelID == idAlvo
                
                for mes in meses {
                    let data = AgendaRecorrencia.data(diaDoMes: recorrencia.diaDoMes,
                                                      em: mes,
                                                      calendario: calendario)
                    let paga = pagarAnteriores && mes.inicio < mesAtual.inicio
                    
                    let despesa = Despesa.registrar(descricao: recorrencia.descricao,
                                                    valor: recorrencia.valor,
                                                    data: data,
                                                    forma: recorrencia.formaPagamento,
                                                    dataPagamento: paga ? data : nil,
                                                    categoria: recorrencia.categoria,
                                                    conta: recorrencia.conta,
                                                    recorrencia: recorrencia,
                                                    lembrete: paga ? .nenhum : .padrao,
                                                    em: contexto,
                                                    agora: hoje,
                                                    calendario: calendario)
                    
                    // O mesmo id nos dois aparelhos (ver IdDeLancamento).
                    despesa.id = IdDeLancamento.daRecorrencia(recorrencia.id,
                                                              em: mes,
                                                              calendario: calendario)
                    
                    criados += 1
                }
                
                if let ultimo = meses.last {
                    recorrencia.ultimoMesGerado = ultimo.referencia
                }
            }
            
            return criados
        }
    }
}
