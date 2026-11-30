//
//  FlightTimesViewModel.swift
//  FlightTimeCalculator
//
//  Created by Gregory Boyd on 10/24/24.
//
import Foundation
import Observation

@MainActor
@Observable
final class FlightTimesViewModel {
    var pilotTimes = [
        Pilot(pic: "0.0", sic: "0.0", crew: "0.0"),
        Pilot(pic: "0.0", sic: "0.0", crew: "0.0"),
        Pilot(pic: "0.0", sic: "0.0", crew: "0.0")
    ]

    private let calculator = ThreePilotFlightCalc()

    func calculateTimes(flightTime: String) {
        //Need to cast flightTime: String to Double:
        let doubleTime = Double(flightTime) ?? 0.0

        let (time1, time2, time3) = calculator.calculateFlightTime(flightTime: doubleTime)

        let pilotOne = Pilot(pic: time1, sic: time2, crew: time3)
        let pilotTwo = Pilot(pic: time2, sic: time3, crew: time1)
        let pilotThree = Pilot(pic: time3, sic: time1, crew: time2)

        pilotTimes = [pilotOne, pilotTwo, pilotThree]
    }
}
