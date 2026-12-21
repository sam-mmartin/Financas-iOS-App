//
//  Receita.swift
//  finance.app
//
//  Created by Samuel on 01/11/26.
//
import Foundation
import SwiftData

@Model
final class Receita {
    #Index<Receita>([\.data])
    
    var id: UUID = UUID()
    var descricao: String = ""
    var valor: Decimal = 0
    var data: Date = Date.now
    var origemRaw: String = "salario"
    var dataRecebimento: Date?
    var conta: Conta?
    
    init(descricao: String, valor: Decimal, data: Date,
         origem: OrigemReceita, dataRecebimento: Date? = nil) {
        self.descricao = descricao
        self.valor = valor
        self.data = data
        self.origemRaw = origem.rawValue
        self.dataRecebimento = dataRecebimento
    }
}

extension Receita {
    var origem: OrigemReceita {
        get { OrigemReceita(rawValue: origemRaw) ?? .outra }
        set { origemRaw = newValue.rawValue }
    }
    
    var recebida: Bool {
        dataRecebimento != nil
    }
    
    /// A ordem das listas: data (mais recente primeiro), descrição e, no empate
    /// completo, o id, para as linhas nunca trocarem de lugar.
    static var maisRecentesPrimeiro: [SortDescriptor<Receita>] {
        [SortDescriptor(\.data, order: .reverse), SortDescriptor(\.descricao), SortDescriptor(\.id)]
    }
    
    /// A ordem do CSV: data (mais antiga primeiro), descrição e id. Duas exportações
    /// do mesmo banco dão o mesmo arquivo.
    static var cronologica: [SortDescriptor<Receita>] {
        [SortDescriptor(\.data), SortDescriptor(\.descricao), SortDescriptor(\.id)]
    }
    
    func marcarComoRecebida(em data: Date = .now) {
        dataRecebimento = data
    }
    
    func marcarComoNaoRecebida() {
        dataRecebimento = nil
    }
    
    func alternarRecebimento() {
        recebida ? marcarComoNaoRecebida() : marcarComoRecebida()
    }
    
    static func noPeriodo(de inicio: Date, ate fim: Date) -> Predicate<Receita> {
        #Predicate {
            $0.data >= inicio && $0.data < fim
        }
    }
    
    static func doMes(_ mes: Mes) -> Predicate<Receita> {
        noPeriodo(de: mes.inicio, ate: mes.fim)
    }
    
    static func comDescricao(_ termo: String) -> Predicate<Receita> {
        #Predicate {
            $0.descricao.localizedStandardContains(termo)
        }
    }
    
    static func doMes(_ mes: Mes, busca: String) -> Predicate<Receita> {
        var partes = [doMes(mes)]
        
        if let termo = Busca.termo(busca) {
            partes.append(comDescricao(termo))
        }
        
        return Predicate(all: partes)
    }
}


