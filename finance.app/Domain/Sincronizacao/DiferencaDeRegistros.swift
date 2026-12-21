//
//  DiferencaDeRegistros.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import Foundation

/// O que muda num tipo de registro para ir de uma cópia a outra.
nonisolated struct DiferencaDeRegistros<Registro: RegistroJuntavel>: Equatable, Sendable {
    /// Novos e alterados, já como devem ficar.
    let gravar: [Registro]
    let excluir: Set<UUID>
    let novos: Int
    /// Só as mudanças que a pessoa percebe: gerar o mês de uma recorrência não conta.
    let alterados: Int
    
    init(de antes: [Registro], para depois: [Registro]) {
        let anteriores = Dictionary(antes.map { ($0.id, $0) },
                                    uniquingKeysWith: { primeiro, _ in primeiro })
        
        gravar = depois.filter { anteriores[$0.id] != $0 }
        excluir = Set(antes.map(\.id)).subtracting(depois.map(\.id))
        novos = gravar.count { anteriores[$0.id] == nil }
        alterados = gravar.count { registro in
            anteriores[registro.id].map { registro.foiEditado(desde: $0) } ?? false
        }
    }
}

nonisolated extension Backup {
    /// O que muda em cada tipo para ir de uma cópia a outra. Só isto é gravado: os
    /// registros iguais não são tocados, e a tela e os lembretes deles também não.
    nonisolated struct Diferenca: Equatable, Sendable {
        let categorias: DiferencaDeRegistros<CategoriaSalva>
        let contas: DiferencaDeRegistros<ContaSalva>
        let recorrencias: DiferencaDeRegistros<RecorrenciaSalva>
        let despesas: DiferencaDeRegistros<DespesaSalva>
        let receitas: DiferencaDeRegistros<ReceitaSalva>
        let transferencias: DiferencaDeRegistros<TransferenciaSalva>
        
        init(de antes: Backup, para depois: Backup) {
            let antes = antes.normalizada()
            let depois = depois.normalizada()
            
            categorias = .init(de: antes.categorias, para: depois.categorias)
            contas = .init(de: antes.contas, para: depois.contas)
            recorrencias = .init(de: antes.recorrencias, para: depois.recorrencias)
            despesas = .init(de: antes.despesas, para: depois.despesas)
            receitas = .init(de: antes.receitas, para: depois.receitas)
            transferencias = .init(de: antes.transferencias, para: depois.transferencias)
        }
        
        var vazia: Bool {
            quantosGravar == 0 && excluidos == 0
        }
        
        var novos: Int {
            categorias.novos + contas.novos + recorrencias.novos
            + despesas.novos + receitas.novos + transferencias.novos
        }
        
        var alterados: Int {
            categorias.alterados + contas.alterados + recorrencias.alterados
            + despesas.alterados + receitas.alterados + transferencias.alterados
        }
        
        var excluidos: Int {
            categorias.excluir.count + contas.excluir.count + recorrencias.excluir.count
            + despesas.excluir.count + receitas.excluir.count + transferencias.excluir.count
        }
        
        private var quantosGravar: Int {
            categorias.gravar.count + contas.gravar.count + recorrencias.gravar.count
            + despesas.gravar.count + receitas.gravar.count + transferencias.gravar.count
        }
        
        /// "3 novos, 1 alterado". `nil` quando não há nada a contar.
        var texto: String? {
            let partes = [(novos, "novo", "novos"),
                          (alterados, "alterado", "alterados"),
                          (excluidos, "excluído", "excluídos")]
                .filter { $0.0 > 0 }
                .map { "\($0.0) \($0.0 == 1 ? $0.1 : $0.2)" }
            
            return partes.isEmpty ? nil : partes.joined(separator: ", ")
        }
    }
}
