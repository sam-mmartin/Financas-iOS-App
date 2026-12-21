//
//  Escolha.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import Foundation

/// As três versões de um registro, e a escolha campo a campo entre elas.
nonisolated struct Escolha<Registro> {
    /// Como estava na última sincronização. `nil` quando o registro nasceu nos dois
    /// aparelhos (o lançamento de uma recorrência, que tem id calculado).
    let base: Registro?
    let local: Registro
    let nuvem: Registro
    
    /// Um mesmo campo mudou nos dois lados, para valores diferentes.
    private(set) var houveConflito = false
    
    init(base: Registro?, local: Registro, nuvem: Registro) {
        self.base = base
        self.local = local
        self.nuvem = nuvem
    }
    
    /// Vale o lado que mudou o campo. Se os dois mudaram, vale este aparelho.
    mutating func campo<Valor: Equatable>(_ caminho: KeyPath<Registro, Valor>) -> Valor {
        let daqui = local[keyPath: caminho]
        let deLa = nuvem[keyPath: caminho]
        
        if daqui == deLa {
            return daqui
        }
        
        if let base {
            let original = base[keyPath: caminho]
            
            if daqui == original {
                return deLa
            }
            
            if deLa == original {
                return daqui
            }
        }
        
        houveConflito = true
        return daqui
    }
    
    /// Um campo que pode estar vazio. Sem base, não dá para saber quem mudou, e o
    /// preenchido ganha do vazio: a conta paga num aparelho não volta a ficar a pagar.
    mutating func opcional<Valor: Equatable>(_ caminho: KeyPath<Registro, Valor?>) -> Valor? {
        if base == nil {
            guard let daqui = local[keyPath: caminho] else {
                return nuvem[keyPath: caminho]
            }
            
            guard nuvem[keyPath: caminho] != nil else {
                return daqui
            }
        }
        
        return campo(caminho)
    }
}
