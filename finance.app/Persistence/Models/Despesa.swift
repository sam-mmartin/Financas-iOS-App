//
//  Despesa.swift
//  finance.app
//
//  Created by Samuel on 30/10/26.
//
import Foundation
import SwiftData

@Model
final class Despesa {
    #Index<Despesa>([\.data], [\.dataPagamento, \.lembrete])
    var id: UUID = UUID()
    var descricao: String = ""
    var valor: Decimal = 0
    var data: Date = Date.now
    var formaPagamentoRaw: String = "pix"
    var dataPagamento: Date?
    var lembrete: Date?
    
    // Localizacao (opcional)
    var latitude: Double?
    var longitude: Double?
    var nomeDoLocal: String?
    
    var categoria: Categoria?
    var recorrencia: Recorrencia?
    var conta: Conta?
    
    init(descricao: String, valor: Decimal, data: Date,
         formaPagamento: FormaPagamento, dataPagamento: Date? = nil,
         categoria: Categoria? = nil) {
        self.descricao = descricao
        self.valor = valor
        self.data = data
        self.formaPagamentoRaw = formaPagamento.rawValue
        self.dataPagamento = dataPagamento
        self.categoria = categoria
    }
}

extension Despesa {
    var paga: Bool { dataPagamento != nil }
    
    var formaPagamento: FormaPagamento {
        get { FormaPagamento(rawValue: formaPagamentoRaw) ?? .outro }
        set { formaPagamentoRaw = newValue.rawValue }
    }
    
    var local: Local? {
        get {
            guard let latitude, let longitude else {
                return nil
            }
            
            return Local(latitude: latitude,
                         longitude: longitude,
                         nome: nomeDoLocal)
        }
        set {
            latitude = newValue?.latitude
            longitude = newValue?.longitude
            nomeDoLocal = newValue?.nome
        }
    }
    
    /// A ordem das listas: data (mais recente primeiro), descrição e, no empate
    /// completo, o id, para as linhas nunca trocarem de lugar.
    static var maisRecentesPrimeiro: [SortDescriptor<Despesa>] {
        [SortDescriptor(\.data, order: .reverse), SortDescriptor(\.descricao), SortDescriptor(\.id)]
    }
    
    /// A ordem do CSV: data (mais antiga primeiro), descrição e id. Duas exportações
    /// do mesmo banco dão o mesmo arquivo.
    static var cronologica: [SortDescriptor<Despesa>] {
        [SortDescriptor(\.data), SortDescriptor(\.descricao), SortDescriptor(\.id)]
    }
    
    static var comLocal: Predicate<Despesa> {
        #Predicate {
            $0.latitude != nil && $0.longitude != nil
        }
    }
    
    static func comLocal(no mes: Mes) -> Predicate<Despesa> {
        Predicate(all: [doMes(mes), comLocal])
    }
    
    func marcarComoPaga(em data: Date = .now) {
        dataPagamento = data
    }
    
    func marcarComoNaoPaga() {
        dataPagamento = nil
    }
    
    func alternarPagamento() {
        paga ? marcarComoNaoPaga() : marcarComoPaga()
    }
    
    static func noPeriodo(de inicio: Date, ate fim: Date) -> Predicate<Despesa> {
        #Predicate {
            $0.data >= inicio && $0.data < fim
        }
    }
    
    static func doMes(_ mes: Mes) -> Predicate<Despesa> {
        noPeriodo(de: mes.inicio, ate: mes.fim)
    }
    
    static func comDescricao(_ termo: String) -> Predicate<Despesa> {
        #Predicate {
            $0.descricao.localizedStandardContains(termo)
        }
    }
    
    static func descritor(_ predicado: Predicate<Despesa>? = nil, ordem: [SortDescriptor<Despesa>] = []) -> FetchDescriptor<Despesa> {
        var descritor = FetchDescriptor(predicate: predicado, sortBy: ordem)
        
        descritor.relationshipKeyPathsForPrefetching = [\.categoria, \.recorrencia]
        
        return descritor
    }
}
