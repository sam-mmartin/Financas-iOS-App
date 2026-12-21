//
//  Validacao.swift
//  finance.app
//
//  Created by Samuel on 11/11/26.
//
import Foundation

nonisolated enum Validacao {
    /// A regra dos formulários de despesa, receita e recorrência:
    /// descrição com texto e valor válido (`valorValido`).
    static func lancamento(descricao: String, valor: Decimal?) -> Bool {
        Busca.termo(descricao) != nil && valorValido(valor)
    }
    
    /// Orçamento da categoria: opcional; quando existe, segue a regra do valor.
    static func orcamento(_ valor: Decimal?) -> Bool {
        guard let valor else {
            return true
        }
        
        return valorValido(valor)
    }
    
    /// Valor em reais: maior que zero e com no máximo duas casas decimais,
    /// que é o que o backup e o CSV conseguem ler de volta.
    static func valorValido(_ valor: Decimal?) -> Bool {
        guard let valor else {
            return false
        }
        
        return valor > 0 && Arredondamento.temNoMaximoCentavos(valor)
    }
    
    /// Para os formulários explicarem por que não dá para salvar:
    /// o valor foi digitado com mais de duas casas decimais.
    static func casasDemais(_ valor: Decimal?) -> Bool {
        guard let valor else {
            return false
        }
        
        return !Arredondamento.temNoMaximoCentavos(valor)
    }
}
