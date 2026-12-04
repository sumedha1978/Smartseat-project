// -------------------------------
// SYSTEM HEALTH MOCKS
// -------------------------------
export const ecuStatusData = [
  { name: "ECU 1", online: 148, offline: 4, status: "online" },
  { name: "ECU 2", online: 150, offline: 2, status: "online" },
//   { name: "Lumbar", online: 146, offline: 6, status: "warning" },
//   { name: "Fan", online: 149, offline: 3, status: "online" },
];

// -------------------------------
// COMFORT & USAGE MOCKS
// -------------------------------
export const comfortUsageData = [
  { name: "Heater ON", value: 42, unit: "min", color: "#f97316" },
  { name: "Fan ON", value: 28, unit: "min", color: "#3b82f6" },
  { name: "Lumbar Adj", value: 2137, unit: "count", color: "#14b8a6" },
  { name: "Suspension", value: 1932, unit: "count", color: "#8b5cf6" },
];

export const temperatureData = [
  { time: "06:00", set: 23, actual: 22.8, deviation: 0.2 },
  { time: "09:00", set: 23, actual: 23.1, deviation: -0.1 },
  { time: "12:00", set: 24, actual: 24.2, deviation: -0.2 },
  { time: "15:00", set: 23, actual: 22.5, deviation: 0.5 },
  { time: "18:00", set: 22, actual: 21.8, deviation: 0.2 },
  { time: "21:00", set: 21, actual: 21.2, deviation: -0.2 },
];

// -------------------------------
// ENERGY PANEL MOCKS
// -------------------------------
export const currentDrawData = [
  { day: "Mon", current: 8.2 },
  { day: "Tue", current: 8.5 },
  { day: "Wed", current: 8.1 },
  { day: "Thu", current: 8.7 },
  { day: "Fri", current: 8.3 },
  { day: "Sat", current: 7.9 },
  { day: "Sun", current: 7.6 },
];

export const idlePowerData = [
  { day: "Mon", power: 0.9 },
  { day: "Tue", power: 0.8 },
  { day: "Wed", power: 0.85 },
  { day: "Thu", power: 0.75 },
  { day: "Fri", power: 0.8 },
  { day: "Sat", power: 0.7 },
  { day: "Sun", power: 0.65 },
];

// -------------------------------
// USER INTERACTION MOCKS
// -------------------------------
export const profileUsageData = [
  { name: "Personalized", value: 68, fill: "#14b8a6" },
  { name: "Manual", value: 32, fill: "#64748b" },
];

export const autoManualData = [
  { name: "Auto (AI/Sensor)", value: 74, color: "#14b8a6" },
  { name: "Manual Override", value: 26, color: "#64748b" },
];

// -------------------------------
// MAINTENANCE MOCKS
// -------------------------------
export const maintenanceData = [
  { name: "Compressor", count: 12847, limit: 16800, health: 76, dueIn: 38, status: "warning" },
  { name: "Valve", count: 8234, limit: 15800, health: 52, dueIn: 67, status: "good" },
  { name: "Heater", health: 94.2, lifespan: 18, status: "good" },
  { name: "Fan Motor", health: 97.8, lifespan: 24, status: "good" },
];

// -------------------------------
// FLEET AGGREGATES MOCKS
// -------------------------------
export const seatsActiveData = [
  { name: "Active", value: 97.4, fill: "#14b8a6" },
  { name: "Offline", value: 2.6, fill: "#e2e8f0" },
];

export const fleetUsageTrendData = [
  { week: "W1", heater: 1245, fan: 987, lumbar: 1876, suspension: 1654 },
  { week: "W2", heater: 1312, fan: 1034, lumbar: 1923, suspension: 1701 },
  { week: "W3", heater: 1289, fan: 1012, lumbar: 1897, suspension: 1689 },
  { week: "W4", heater: 1401, fan: 1098, lumbar: 2001, suspension: 1756 },
];

export const topFaultsData = [
  { name: "Sensor Error", value: 12, color: "#ef4444" },
  { name: "Heater Fault", value: 8, color: "#f97316" },
  { name: "Pressure Low", value: 6, color: "#eab308" },
  { name: "Connection Lost", value: 4, color: "#f59e0b" },
  { name: "Other", value: 3, color: "#64748b" },
];

// -------------------------------
// DEFAULT EXPORT (optional)
// -------------------------------
export default {
  ecuStatusData,
  comfortUsageData,
  temperatureData,
  currentDrawData,
  idlePowerData,
  profileUsageData,
  autoManualData,
  maintenanceData,
  seatsActiveData,
  fleetUsageTrendData,
  topFaultsData
};
