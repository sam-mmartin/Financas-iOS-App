//
//  SeletorLocalView.swift
//  finance.app
//
//  Created by Samuel on 04/11/26.
//
import SwiftUI
import MapKit

struct SeletorLocalView: View {
    let aoEscolher: (Local) -> Void
    
    @Environment(\.dismiss) private var dismiss
    @State private var posicao: MapCameraPosition
    @State private var escolhido: CLLocationCoordinate2D?
    @State private var buscandoNome = false
    @State private var tarefaNome: Task<Void, Never>?
    
    private static let regiaoPadrao = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: -15.768237251198912,
                                       longitude: -47.788873946529556),
        latitudinalMeters: 20_000,
        longitudinalMeters: 20_000
    )
    
    init(inicial: Local?, aoEscolher: @escaping (Local) -> Void) {
        self.aoEscolher = aoEscolher
        
        if let inicial {
            let coordenada = CLLocationCoordinate2D(latitude: inicial.latitude,
                                                    longitude: inicial.longitude)
            _escolhido = State(initialValue: coordenada)
            _posicao = State(initialValue: .region(MKCoordinateRegion(
                center: coordenada,
                latitudinalMeters: 800,
                longitudinalMeters: 800
            )))
        } else {
            _posicao = State(initialValue: .userLocation(fallback: .region(Self.regiaoPadrao)))
        }
    }
    
    var body: some View {
        NavigationStack {
            MapReader { mapa in
                Map(position: $posicao) {
                    UserAnnotation()
                    
                    if let escolhido {
                        Marker("Despesa", systemImage: "mappin", coordinate: escolhido)
                    }
                }
                .onTapGesture(coordinateSpace: .local) { ponto in
                    guard !buscandoNome,
                          let coordenada = mapa.convert(ponto, from: .local) else {
                        return
                    }
                    
                    withAnimation {
                        escolhido = coordenada
                    }
                }
                .mapControls {
                    MapUserLocationButton()
                    MapCompass()
                    MapScaleView()
                }
            }
            .safeAreaInset(edge: .bottom) {
                Text(escolhido == nil
                     ? "\(Palavra.toque) no mapa para marcar onde a despesa aconteceu."
                     : "\(Palavra.toque) em outro ponto para mudar.")
                .font(.footnote)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .glassEffect(in: .capsule)
                .padding(.bottom, 8)
            }
            .navigationTitle("Escolher local")
            .tamanhoDaFolha(largura: 680, altura: 520)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if buscandoNome {
                        ProgressView()
                    } else {
                        Button("Usar", action: confirmar)
                            .disabled(escolhido == nil)
                    }
                }
            }
        }
        .onDisappear {
            tarefaNome?.cancel()
        }
    }
    
    private func confirmar() {
        guard let escolhido, !buscandoNome else {
            return
        }
        
        buscandoNome = true
        
        tarefaNome = Task {
            let nome = await Localizador.nome(latitude: escolhido.latitude,
                                              longitude: escolhido.longitude)
            
            guard !Task.isCancelled else {
                return
            }
            
            aoEscolher(Local(latitude: escolhido.latitude,
                             longitude: escolhido.longitude,
                             nome: nome))
            dismiss()
        }
    }
}

#Preview {
    SeletorLocalView(inicial: nil) { _ in }
}
