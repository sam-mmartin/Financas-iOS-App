//
//  RascunhoCategoria.swift
//  finance.app
//
//  Created by Samuel on 12/11/26.
//
import Foundation
import SwiftData

/// Os campos do formulário de categoria, a validação e o salvar, fora da view,
/// no molde de RascunhoDespesa, RascunhoReceita e RascunhoRecorrencia.
struct RascunhoCategoria {
    var nome: String
    var icone: String
    var orcamento: Decimal?
    
    /// A categoria em edição não conta como repetida dela mesma.
    private let idOriginal: UUID?
    
    init(categoria: Categoria?) {
        nome = categoria?.nome ?? ""
        icone = categoria?.icone ?? "tag"
        orcamento = categoria?.orcamentoMensal
        idOriginal = categoria?.id
    }
    
    /// O nome sem espaços nas pontas; `nil` quando não sobra texto.
    var nomeLimpo: String? {
        Busca.termo(nome)
    }
    
    /// Mesma regra da importação: sem distinguir maiúsculas nem espaços nas pontas
    /// (NomeCategoria.chave); acento continua distinguindo.
    func nomeRepetido(em existentes: [Categoria]) -> Bool {
        guard let nomeLimpo else {
            return false
        }
        
        let chave = NomeCategoria.chave(nomeLimpo)
        
        return existentes.contains {
            $0.id != idOriginal && NomeCategoria.chave($0.nome) == chave
        }
    }
    
    /// Orçamento é opcional; quando existe, segue a regra do valor
    /// (maior que zero, no máximo duas casas).
    var orcamentoInvalido: Bool {
        !Validacao.orcamento(orcamento)
    }
    
    /// Para o rodapé do formulário: o orçamento tem mais de duas casas decimais.
    var orcamentoComCasasDemais: Bool {
        Validacao.casasDemais(orcamento)
    }
    
    func podeSalvar(existentes: [Categoria]) -> Bool {
        nomeLimpo != nil && !nomeRepetido(em: existentes) && !orcamentoInvalido
    }
    
    /// Grava os campos; não salva o contexto (autosave), como os outros rascunhos.
    @discardableResult
    func salvar(editando categoria: Categoria?, existentes: [Categoria], em contexto: ModelContext) -> Categoria? {
        guard podeSalvar(existentes: existentes), let nomeLimpo else {
            return nil
        }
        
        guard let categoria else {
            let nova = Categoria(nome: nomeLimpo,
                                 icone: icone,
                                 orcamentoMensal: orcamento)
            contexto.insert(nova)
            
            return nova
        }
        
        categoria.nome = nomeLimpo
        categoria.icone = icone
        categoria.orcamentoMensal = orcamento
        
        return categoria
    }
}
