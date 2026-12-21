//
//  Backup+Aplicacao.swift
//  finance.app
//
//  Created by Samuel on 21/12/26.
//
import Foundation
import SwiftData

extension Backup {
    /// Deixa o banco igual a esta cópia, gravando só o que mudou. Tudo ou nada e fora
    /// do desfazer, pelo `gravarEmLote`.
    ///
    /// Diferente de `gravar(em:)`, que só aceita um banco vazio: aqui o banco está em
    /// uso, e quem decidiu o que fica foi a `Juncao`.
    @MainActor
    @discardableResult
    func aplicar(em contexto: ModelContext) throws -> Diferenca {
        try validar()
        
        let diferenca = Diferenca(de: try Backup(de: contexto), para: self)
        
        guard !diferenca.vazia else {
            return diferenca
        }
        
        try contexto.gravarEmLote {
            var categorias = try Self.porId(\Categoria.id, em: contexto)
            var contas = try Self.porId(\Conta.id, em: contexto)
            var recorrencias = try Self.porId(\Recorrencia.id, em: contexto)
            var despesas = try Self.porId(\Despesa.id, em: contexto)
            var receitas = try Self.porId(\Receita.id, em: contexto)
            var transferencias = try Self.porId(\Transferencia.id, em: contexto)
            
            // Primeiro quem é apontado, depois quem aponta.
            for salva in diferenca.categorias.gravar {
                let categoria = Self.obter(salva.id, de: &categorias, em: contexto) {
                    let nova = Categoria(nome: salva.nome)
                    nova.id = salva.id
                    return nova
                }
                categoria.nome = salva.nome
                categoria.icone = salva.icone
                categoria.orcamentoMensal = salva.orcamentoMensal?.decimal
            }
            
            for salva in diferenca.contas.gravar {
                let conta = Self.obter(salva.id, de: &contas, em: contexto) {
                    let nova = Conta(nome: salva.nome, tipo: .outra)
                    nova.id = salva.id
                    return nova
                }
                conta.nome = salva.nome
                conta.tipoRaw = salva.tipo                          // como veio, mesmo desconhecido
                conta.saldoInicial = salva.saldoInicial.decimal
            }
            
            for salva in diferenca.recorrencias.gravar {
                let recorrencia = Self.obter(salva.id, de: &recorrencias, em: contexto) {
                    let nova = Recorrencia(descricao: salva.descricao,
                                           valor: salva.valor.decimal,
                                           formaPagamento: .outro,
                                           diaDoMes: salva.diaDoMes,
                                           inicio: salva.inicio)
                    nova.id = salva.id
                    return nova
                }
                recorrencia.descricao = salva.descricao
                recorrencia.valor = salva.valor.decimal
                recorrencia.formaPagamentoRaw = salva.formaPagamento
                recorrencia.diaDoMes = salva.diaDoMes
                recorrencia.inicio = salva.inicio
                recorrencia.fim = salva.fim
                recorrencia.ultimoMesGerado = salva.ultimoMesGerado
                recorrencia.categoria = salva.categoria.flatMap { categorias[$0] }
                recorrencia.conta = salva.conta.flatMap { contas[$0] }
            }
            
            for salva in diferenca.despesas.gravar {
                let despesa = Self.obter(salva.id, de: &despesas, em: contexto) {
                    let nova = Despesa(descricao: salva.descricao,
                                       valor: salva.valor.decimal,
                                       data: salva.data,
                                       formaPagamento: .outro)
                    nova.id = salva.id
                    return nova
                }
                despesa.descricao = salva.descricao
                despesa.valor = salva.valor.decimal
                despesa.data = salva.data
                despesa.formaPagamentoRaw = salva.formaPagamento
                despesa.dataPagamento = salva.dataPagamento
                despesa.lembrete = salva.lembrete
                despesa.local = salva.local
                despesa.categoria = salva.categoria.flatMap { categorias[$0] }
                despesa.recorrencia = salva.recorrencia.flatMap { recorrencias[$0] }
                despesa.conta = salva.conta.flatMap { contas[$0] }
            }
            
            for salva in diferenca.receitas.gravar {
                let receita = Self.obter(salva.id, de: &receitas, em: contexto) {
                    let nova = Receita(descricao: salva.descricao,
                                       valor: salva.valor.decimal,
                                       data: salva.data,
                                       origem: .outra)
                    nova.id = salva.id
                    return nova
                }
                receita.descricao = salva.descricao
                receita.valor = salva.valor.decimal
                receita.data = salva.data
                receita.origemRaw = salva.origem
                receita.dataRecebimento = salva.dataRecebimento
                receita.conta = salva.conta.flatMap { contas[$0] }
            }
            
            for salva in diferenca.transferencias.gravar {
                let transferencia = Self.obter(salva.id, de: &transferencias, em: contexto) {
                    Transferencia(id: salva.id,
                                  data: salva.data,
                                  valor: salva.valor.decimal,
                                  origemID: salva.origem,
                                  destinoID: salva.destino)
                }
                transferencia.data = salva.data
                transferencia.valor = salva.valor.decimal
                transferencia.origemID = salva.origem
                transferencia.destinoID = salva.destino
                transferencia.observacao = salva.observacao
            }
            
            // As exclusões por último: quem apontava para estes itens já foi religado.
            Self.excluir(diferenca.transferencias.excluir, de: transferencias, em: contexto)
            Self.excluir(diferenca.receitas.excluir, de: receitas, em: contexto)
            Self.excluir(diferenca.despesas.excluir, de: despesas, em: contexto)
            Self.excluir(diferenca.recorrencias.excluir, de: recorrencias, em: contexto)
            Self.excluir(diferenca.contas.excluir, de: contas, em: contexto)
            Self.excluir(diferenca.categorias.excluir, de: categorias, em: contexto)
        }
        
        return diferenca
    }
    
    @MainActor
    private static func porId<Modelo: PersistentModel>(_ id: KeyPath<Modelo, UUID>,
                                                       em contexto: ModelContext) throws -> [UUID: Modelo] {
        Dictionary(try contexto.fetch(FetchDescriptor<Modelo>()).map { ($0[keyPath: id], $0) },
                   uniquingKeysWith: { primeiro, _ in primeiro })
    }
    
    /// O modelo com este id, ou um novo já inserido no banco.
    @MainActor
    private static func obter<Modelo: PersistentModel>(_ id: UUID,
                                                       de modelos: inout [UUID: Modelo],
                                                       em contexto: ModelContext,
                                                       criar: () -> Modelo) -> Modelo {
        if let existente = modelos[id] {
            return existente
        }
        
        let novo = criar()
        contexto.insert(novo)
        modelos[id] = novo
        
        return novo
    }
    
    @MainActor
    private static func excluir<Modelo: PersistentModel>(_ ids: Set<UUID>,
                                                         de modelos: [UUID: Modelo],
                                                         em contexto: ModelContext) {
        for id in ids {
            if let modelo = modelos[id] {
                contexto.delete(modelo)
            }
        }
    }
}
