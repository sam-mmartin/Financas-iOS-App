//
//  MapaDespesasView.swift
//  finance.app
//
//  Created by Samuel on 14/11/26.
//
import SwiftUI
import SwiftData
import MapKit

struct MapaDespesasView: View {
    @State private var mes = Mes()
    
    var body: some View {
        MapaDoMes(mes: mes)
            .id(mes)
            .navigationTitle("Mapa das despesas")
            .seletorDeMes($mes)
    }
}

private struct MapaDoMes: View {
    @Query private var despesas: [Despesa]
    
    @State private var camera: MapCameraPosition = .automatic
    @State private var selecionado: PersistentIdentifier?
    
    init(mes: Mes) {
        _despesas = Query(Despesa.descritor(Despesa.comLocal(no: mes),
                                            ordem: Despesa.maisRecentesPrimeiro))
    }
    
    private struct Ponto: Identifiable {
        let id: PersistentIdentifier
        let descricao: String
        let valor: Decimal
        let icone: String
        let coordenada: CLLocationCoordinate2D
    }
    
    private var pontos: [Ponto] {
        despesas.compactMap { despesa in
            guard let local = despesa.local else {
                return nil
            }
            
            let icone = despesa.categoria?.icone ?? "mappin"
            
            return Ponto(id: despesa.persistentModelID,
                         descricao: despesa.descricao,
                         valor: despesa.valor,
                         icone: SimboloSF.existe(icone) ? icone : "mappin",
                         coordenada: CLLocationCoordinate2D(latitude: local.latitude,
                                                            longitude: local.longitude))
        }
    }
    
    var body: some View {
        let pontos = pontos
        
        if pontos.isEmpty {
            ContentUnavailableView("Nenhuma despesa com local neste mês",
                                   systemImage: "mappin.slash",
                                   description: Text("Ao registrar uma despesa, use - Usar local atual - ou - Escolher no mapa - para ela aparecer aqui."))
        } else {
            Map(position: $camera, selection: $selecionado) {
                ForEach(pontos) { ponto in
                    Marker(ponto.descricao,
                           systemImage: ponto.icone,
                           coordinate: ponto.coordenada)
                    .tint(Color.accentColor)
                    .annotationTitles(.hidden)
                    .tag(ponto.id)
                }
            }
            .safeAreaInset(edge: .bottom) {
                if let ponto = pontos.first(where: {
                    $0.id == selecionado
                }) {
                    cartao(ponto)
                }
            }
        }
    }
    
    // MARK: - Peças
    
    private func cartao(_ ponto: Ponto) -> some View {
        HStack {
            Text(ponto.descricao)
                .font(.headline)
                .lineLimit(2)
            
            Spacer()
            
            Text(ponto.valor, format: .reais)
                .font(.headline)
                .monospacedDigit()
        }
        .padding()
        .background(.regularMaterial, in: .rect(cornerRadius: 16))
        .padding()
        .accessibilityElement(children: .combine)
    }
}
