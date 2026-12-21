//
//  AgendaRecorrencia.swift
//  finance.app
//
//  Created by Samuel on 05/11/26.
//
import Foundation

nonisolated enum AgendaRecorrencia {
    nonisolated enum Situacao: Equatable {
        case semPrazo
        case ate(Date)
        case encerrada
    }
    
    static let anosDeHistorico = 5
    
    /// A data mais antiga aceita para o primeiro lançamento: um ano digitado errado
    /// não cria centenas de despesas ao salvar.
    static func inicioMaisAntigo(hoje: Date, calendario: Calendar) -> Date {
        let limite = calendario.date(byAdding: .year,
                                     value: -anosDeHistorico,
                                     to: hoje) ?? hoje
        
        return Mes(contendo: limite, calendario: calendario).inicio
    }
    
    /// O primeiro mês que ainda pode ganhar lançamento: o seguinte ao último gerado,
    /// mas nunca antes do início. Adiar o início pausa os lançamentos até lá.
    static func proximoMes(inicio: Date, ultimoGerado: Date?, calendario: Calendar) -> Mes {
        let primeiro = Mes(contendo: inicio, calendario: calendario)
        
        guard let ultimoGerado else {
            return primeiro
        }
        
        let seguinte = Mes(contendo: ultimoGerado, calendario: calendario).seguinte
        
        return seguinte.inicio > primeiro.inicio ? seguinte : primeiro
    }
    
    /// Encerrada quando não sobra mês a gerar: o prazo acabou antes do próximo
    /// lançamento (o último já foi criado, ou "Encerrar agora") ou antes do mês atual.
    static func situacao(inicio: Date, fim: Date?, ultimoGerado: Date?, hoje: Date, calendario: Calendar) -> Situacao {
        guard let fim else {
            return .semPrazo
        }
        
        let atual = Mes(contendo: hoje, calendario: calendario)
        let proximo = proximoMes(inicio: inicio,
                                 ultimoGerado: ultimoGerado,
                                 calendario: calendario)
        
        return fim < proximo.inicio || fim < atual.inicio ? .encerrada : .ate(fim)
    }
    
    static func mesesPendentes(inicio: Date, fim: Date?, ultimoGerado: Date?, hoje: Date, calendario: Calendar) -> [Mes] {
        let atual = Mes(contendo: hoje, calendario: calendario)
        var mes = proximoMes(inicio: inicio,
                             ultimoGerado: ultimoGerado,
                             calendario: calendario)
        var pendentes: [Mes] = []
        
        while mes.inicio <= atual.inicio {
            if let fim, mes.inicio > fim {
                break
            }
            
            pendentes.append(mes)
            mes = mes.seguinte
        }
        
        return pendentes
    }
    
    static func data(diaDoMes: Int, em mes: Mes, calendario: Calendar) -> Date {
        let dias = calendario.range(of: .day,
                                    in: .month,
                                    for: mes.inicio)?.count ?? 28
        
        var componentes = calendario.dateComponents([.year, .month],
                                                    from: mes.inicio)
        componentes.day = min(max(diaDoMes, 1), dias)
        componentes.hour = 12
        
        return calendario.date(from: componentes) ?? mes.inicio
    }
    
    static func fim(inicio: Date, totalDeLancamentos total: Int, calendario: Calendar) -> Date {
        let primeiro = Mes(contendo: inicio, calendario: calendario).referencia
        
        return calendario.date(byAdding: .month,
                               value: max(total, 1) - 1,
                               to: primeiro) ?? primeiro
    }
    
    static func totalDeLancamentos(inicio: Date, fim: Date, calendario: Calendar) -> Int {
        let primeiro = Mes(contendo: inicio, calendario: calendario).inicio
        let ultimo = Mes(contendo: fim, calendario: calendario).inicio
        
        return (calendario.dateComponents([.month],
                                          from: primeiro,
                                          to: ultimo).month ?? 0) + 1
    }
    
    /// Com lançamentos: o prazo para no último mês gerado. Sem nenhum: no mês
    /// anterior ao início, e nada chega a ser gerado.
    static func fimAoEncerrar(inicio: Date, ultimoGerado: Date?, calendario: Calendar) -> Date {
        if let ultimoGerado {
            return Mes(contendo: ultimoGerado, calendario: calendario).referencia
        }
        
        return Mes(contendo: inicio, calendario: calendario).anterior.referencia
    }
}
