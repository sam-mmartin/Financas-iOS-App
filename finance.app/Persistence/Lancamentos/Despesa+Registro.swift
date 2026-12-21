//
//  Despesa+Registro.swift
//  finance.app
//
//  Created by Samuel on 07/11/26.
//
import Foundation
import SwiftData

extension Despesa {
    nonisolated enum LembreteInicial: Equatable {
        case padrao
        case nenhum
        case em(Date)
    }
    
    @MainActor
    @discardableResult
    static func registrar(descricao: String, valor: Decimal, data: Date, forma: FormaPagamento, dataPagamento: Date? = nil, categoria: Categoria? = nil, conta: Conta? = nil, local: Local? = nil, recorrencia: Recorrencia? = nil, lembrete: LembreteInicial = .padrao, em contexto: ModelContext, agora: Date = .now, calendario: Calendar = .current) -> Despesa {
        let texto = descricao.trimmingCharacters(in: .whitespacesAndNewlines)
        
        let despesa = Despesa(descricao: texto,
                              valor: valor,
                              data: data,
                              formaPagamento: forma,
                              dataPagamento: dataPagamento,
                              categoria: categoria)
        
        despesa.conta = conta
        despesa.local = local
        despesa.recorrencia = recorrencia
        
        switch lembrete {
        case .padrao:
            despesa.lembrete = Lembretes.padrao(para: data,
                                                agora: agora,
                                                calendario: calendario)
        case .nenhum:
            despesa.lembrete = nil
        case .em(let quando):
            despesa.lembrete = quando
        }
        
        contexto.insert(despesa)
        
        return despesa
    }
}
