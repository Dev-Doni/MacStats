#ifndef Sensors_h
#define Sensors_h

/// Mittlere Chip-Temperatur in °C, oder -1, wenn kein Sensor antwortet.
double MSReadChipTemperature(void);

/// Anzahl der Lüfter (0 bei lüfterlosen Macs).
int MSFanCount(void);

/// Aktuelle bzw. maximale Drehzahl eines Lüfters in U/min, oder -1.
double MSFanSpeed(int index);
double MSFanMaxSpeed(int index);

#endif
