//
//  Uniao.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import Foundation

nonisolated extension Backup {
    /// Une categorias e contas repetidas e solta as referências que ficaram sem dono.
    /// Cada aparelho segue as regras dos formulários, mas os dois juntos podem
    /// quebrá-las: "Mercado" criada nos dois, ou uma conta excluída num e usada no outro.
    ///
    /// - Parameter preferidos: entre os repetidos, fica o que tem um destes ids (os da
    ///   nuvem), para mexer no menor número de lançamentos.
    func semRepetidosNemOrfaos(preferindo preferidos: Set<UUID>) -> (copia: Backup, avisos: [Juncao.Conflito]) {
        let categorias = Self.unir(categorias, preferindo: preferidos) {
            NomeCategoria.chave($0.nome)
        } completar: { fica, sai in
            fica.orcamentoMensal = fica.orcamentoMensal ?? sai.orcamentoMensal
            
            if fica.icone == "tag" {
                fica.icone = sai.icone
            }
            
            return nil
        }
        
        let contas = Self.unir(contas, preferindo: preferidos) {
            NomeCategoria.chave($0.nome) + "|" + $0.tipo
        } completar: { fica, sai in
            guard fica.saldoInicial != sai.saldoInicial, sai.saldoInicial.decimal != 0 else {
                return nil
            }
            
            if fica.saldoInicial.decimal == 0 {
                fica.saldoInicial = sai.saldoInicial
                return nil
            }
            
            return .saldosDiferentes(fica.rotulo)
        }
        
        let idsRecorrencias = Set(recorrencias.map(\.id))
        var avisos = categorias.avisos + contas.avisos
        var copia = self
        
        copia.categorias = categorias.registros
        copia.contas = contas.registros
        
        for i in copia.recorrencias.indices {
            copia.recorrencias[i].categoria = categorias.destino(de: recorrencias[i].categoria)
            copia.recorrencias[i].conta = contas.destino(de: recorrencias[i].conta)
        }
        
        for i in copia.despesas.indices {
            copia.despesas[i].categoria = categorias.destino(de: despesas[i].categoria)
            copia.despesas[i].conta = contas.destino(de: despesas[i].conta)
            
            if let recorrencia = despesas[i].recorrencia, !idsRecorrencias.contains(recorrencia) {
                copia.despesas[i].recorrencia = nil
            }
        }
        
        for i in copia.receitas.indices {
            copia.receitas[i].conta = contas.destino(de: receitas[i].conta)
        }
        
        // Como no app: sem uma das contas, a transferência não existe.
        copia.transferencias = transferencias.compactMap { transferencia in
            guard let origem = contas.destino(de: transferencia.origem),
                  let destino = contas.destino(de: transferencia.destino),
                  origem != destino else {
                avisos.append(.transferenciaSemConta(transferencia.rotulo))
                return nil
            }
            
            var religada = transferencia
            religada.origem = origem
            religada.destino = destino
            return religada
        }
        
        return (copia, avisos)
    }
    
    /// O resultado de unir os repetidos: o que ficou, e para onde foi cada id.
    private nonisolated struct Uniao<Registro> {
        var registros: [Registro] = []
        var destinos: [UUID: UUID] = [:]
        var avisos: [Juncao.Conflito] = []
        
        /// `nil` para uma referência vazia ou para um item que não existe mais.
        func destino(de id: UUID?) -> UUID? {
            id.flatMap { destinos[$0] }
        }
    }
    
    private static func unir<Registro: RegistroJuntavel>(_ registros: [Registro],
                                                         preferindo preferidos: Set<UUID>,
                                                         chave: (Registro) -> String,
                                                         completar: (inout Registro, Registro) -> Juncao.Conflito?) -> Uniao<Registro> {
        var uniao = Uniao<Registro>()
        var posicoes: [String: Int] = [:]
        let ordenados = registros.filter { preferidos.contains($0.id) }
            + registros.filter { !preferidos.contains($0.id) }
        
        for registro in ordenados {
            let chave = chave(registro)
            
            guard let posicao = posicoes[chave] else {
                posicoes[chave] = uniao.registros.count
                uniao.destinos[registro.id] = registro.id
                uniao.registros.append(registro)
                continue
            }
            
            uniao.destinos[registro.id] = uniao.registros[posicao].id
            uniao.avisos.append(.repetidoUnido(registro.rotulo))
            
            if let aviso = completar(&uniao.registros[posicao], registro) {
                uniao.avisos.append(aviso)
            }
        }
        
        return uniao
    }
}
