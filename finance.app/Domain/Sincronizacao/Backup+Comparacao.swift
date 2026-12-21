//
//  Backup+Comparacao.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import Foundation

nonisolated extension Backup {
    var vazia: Bool {
        categorias.isEmpty && contas.isEmpty && recorrencias.isEmpty
        && despesas.isEmpty && receitas.isEmpty && transferencias.isEmpty
    }
    
    /// A cópia pronta para comparar: datas em segundos inteiros e listas em ordem de
    /// id. O banco guarda frações de segundo que o JSON arredonda; sem isto, um
    /// registro que ninguém tocou pareceria editado.
    func normalizada() -> Backup {
        var copia = self
        copia.versao = Backup.versaoAtual
        copia.geradaEm = geradaEm.semFracao
        
        copia.categorias.sort { $0.id.vemAntes(de: $1.id) }
        copia.contas.sort { $0.id.vemAntes(de: $1.id) }
        
        copia.recorrencias = recorrencias.map {
            var item = $0
            item.inicio = item.inicio.semFracao
            item.fim = item.fim?.semFracao
            item.ultimoMesGerado = item.ultimoMesGerado?.semFracao
            return item
        }
        .sorted { $0.id.vemAntes(de: $1.id) }
        
        copia.despesas = despesas.map {
            var item = $0
            item.data = item.data.semFracao
            item.dataPagamento = item.dataPagamento?.semFracao
            item.lembrete = item.lembrete?.semFracao
            return item
        }
        .sorted { $0.id.vemAntes(de: $1.id) }
        
        copia.receitas = receitas.map {
            var item = $0
            item.data = item.data.semFracao
            item.dataRecebimento = item.dataRecebimento?.semFracao
            return item
        }
        .sorted { $0.id.vemAntes(de: $1.id) }
        
        copia.transferencias = transferencias.map {
            var item = $0
            item.data = item.data.semFracao
            return item
        }
        .sorted { $0.id.vemAntes(de: $1.id) }
        
        return copia
    }
    
    /// Se as duas têm os mesmos dados, sem olhar quando foram geradas.
    func mesmosDados(que outra: Backup) -> Bool {
        var a = normalizada()
        let b = outra.normalizada()
        a.geradaEm = b.geradaEm
        
        return a == b
    }
}

private nonisolated extension UUID {
    /// A mesma ordem do texto do id, sem montar o texto: com milhares de lançamentos,
    /// os textos eram quase todo o custo da sincronização.
    func vemAntes(de outro: UUID) -> Bool {
        withUnsafeBytes(of: uuid) { daqui in
            withUnsafeBytes(of: outro.uuid) { deLa in
                daqui.lexicographicallyPrecedes(deLa)
            }
        }
    }
}

private nonisolated extension Date {
    /// Para baixo: arredondar para cima levaria 23:59:59,7 para o dia seguinte.
    var semFracao: Date {
        Date(timeIntervalSinceReferenceDate: timeIntervalSinceReferenceDate.rounded(.down))
    }
}
