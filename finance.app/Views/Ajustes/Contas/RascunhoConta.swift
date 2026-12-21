//
//  RascunhoConta.swift
//  finance.app
//
//  Created by Samuel on 19/12/26.
//
import Foundation
import SwiftData

/// Os campos do formulário de conta, a validação e o salvar, fora da view,
/// no molde dos outros rascunhos.
struct RascunhoConta {
    var nome: String
    var tipo: TipoConta
    /// Vazio vale zero. Pode ser negativo: cartão com fatura em aberto, cheque especial.
    var saldoInicial: Decimal?
    /// Se o saldo inicial é negativo (cheque especial). Ligar ou desligar troca o
    /// sinal do que já foi digitado.
    var saldoNegativo: Bool {
        didSet {
            saldoInicial = AjusteDeSaldo.comSinal(saldoInicial, negativo: saldoNegativo)
        }
    }
    
    /// O saldo como o campo mostra: sem sinal, porque o teclado numérico não tem o
    /// menos. O sinal vem de `saldoNegativo`.
    var saldoDigitado: Decimal? {
        get { saldoInicial.map { abs($0) } }
        set { saldoInicial = AjusteDeSaldo.comSinal(newValue, negativo: saldoNegativo) }
    }
    
    /// A conta em edição não conta como repetida dela mesma.
    private let idOriginal: UUID?
    private let saldoInicialOriginal: Decimal
    
    init(conta: Conta?) {
        nome = conta?.nome ?? ""
        tipo = conta?.tipo ?? .corrente
        saldoInicial = conta?.saldoInicial
        idOriginal = conta?.id
        saldoInicialOriginal = conta?.saldoInicial ?? 0
        saldoNegativo = (conta?.saldoInicial ?? 0) < 0
    }
    
    /// O nome sem espaços nas pontas; `nil` quando não sobra texto.
    var nomeLimpo: String? {
        Busca.termo(nome)
    }
    
    /// Mesmo nome (sem distinguir maiúsculas nem espaços nas pontas, como nas
    /// categorias) e mesmo tipo. "Nubank" pode ser conta corrente e cartão.
    func nomeRepetido(em existentes: [Conta]) -> Bool {
        guard let nomeLimpo else {
            return false
        }
        
        let chave = NomeCategoria.chave(nomeLimpo)
        
        return existentes.contains {
            $0.id != idOriginal && $0.tipo == tipo && NomeCategoria.chave($0.nome) == chave
        }
    }
    
    var saldoComCasasDemais: Bool {
        Validacao.casasDemais(saldoInicial)
    }
    
    /// Na edição, o saldo inicial mudou: o formulário avisa que isso muda o saldo
    /// de todos os meses. Para acertar só o saldo de hoje, existe o ajuste.
    var mudouSaldoInicial: Bool {
        idOriginal != nil && (saldoInicial ?? 0) != saldoInicialOriginal
    }
    
    func podeSalvar(existentes: [Conta]) -> Bool {
        nomeLimpo != nil && !nomeRepetido(em: existentes) && !saldoComCasasDemais
    }
    
    /// Grava os campos; não salva o contexto, como os outros rascunhos.
    @discardableResult
    func salvar(editando conta: Conta?, existentes: [Conta], em contexto: ModelContext) -> Conta? {
        guard podeSalvar(existentes: existentes), let nomeLimpo else {
            return nil
        }
        
        let saldo = saldoInicial ?? 0
        
        guard let conta else {
            let nova = Conta(nome: nomeLimpo, tipo: tipo, saldoInicial: saldo)
            contexto.insert(nova)
            
            return nova
        }
        
        conta.nome = nomeLimpo
        conta.tipo = tipo
        conta.saldoInicial = saldo
        
        return conta
    }
}
