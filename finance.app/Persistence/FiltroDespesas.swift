//
//  FiltroDespesas.swift
//  finance.app
//
//  Created by Samuel on 02/11/26.
//
import Foundation
import SwiftData

struct FiltroDespesas: Equatable {
    enum Status: CaseIterable, Identifiable {
        case todas, pagas, aPagar
        var id: Self { self }
        var nome: String {
            switch self {
            case .todas: "Todas"
            case .pagas: "Pagas"
            case .aPagar: "A pagar"
            }
        }
    }
    
    enum FiltroCategoria: Hashable {
        case todas
        case semCategoria
        case categoria(PersistentIdentifier)
    }
    
    var texto = ""
    var status = Status.todas
    var forma: FormaPagamento?
    var categoria = FiltroCategoria.todas
    
    var temFiltros: Bool {
        status != .todas || forma != nil || categoria != .todas
    }
    
    mutating func limparFiltros() {
        status = .todas
        forma = nil
        categoria = .todas
    }
    
    /// A categoria filtrada pode ser excluída em Ajustes: sem isto, o filtro
    /// continuaria apontando para ela e a lista ficaria vazia sem motivo aparente.
    mutating func conferirCategoria(existentes: Set<PersistentIdentifier>) {
        if case .categoria(let id) = categoria, !existentes.contains(id) {
            categoria = .todas
        }
    }
    
    func predicado(mes: Mes) -> Predicate<Despesa> {
        var partes = [Despesa.doMes(mes)]
        
        if let termo = Busca.termo(texto) {
            partes.append(Despesa.comDescricao(termo))
        }
        
        switch status {
        case .todas: break
        case .pagas: partes.append(#Predicate<Despesa> { $0.dataPagamento != nil })
        case .aPagar: partes.append(#Predicate<Despesa> { $0.dataPagamento == nil })
        }
        
        if let forma {
            let raw = forma.rawValue
            partes.append(#Predicate<Despesa> { $0.formaPagamentoRaw == raw })
        }
        
        switch categoria {
        case .todas: break
        case .semCategoria:
            partes.append(#Predicate<Despesa> { $0.categoria == nil })
        case .categoria(let id):
            partes.append(#Predicate<Despesa> { $0.categoria?.persistentModelID == id })
        }
        
        return Predicate(all: partes)
    }
}
