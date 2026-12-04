import apiClient from "./apiClient";

const BASE_URL = "seatstats/";

class SeatStatsService {
  async getSeatStats(userId) {
    const res = await apiClient.get(`${BASE_URL}stats/${userId}`);
    return res.data;
  }

  async getDailyOccupiedHours(userId, offset = 0) {
    const res = await apiClient.get(`${BASE_URL}occupancy/daily/${userId}?offset=${offset}`);
    return res.data;
  }

  async getWeeklyOccupiedHours(userId, offset = 0) {
    const res = await apiClient.get(`${BASE_URL}occupancy/weekly/${userId}?offset=${offset}`);
    return res.data;
  }

  async getWeeklyTrend() {
    const res = await apiClient.get(`${BASE_URL}weekly-trend`);
    return res.data;
  }

  async getComfortUsageTrend(offset = 0) {
    const res = await apiClient.get(`${BASE_URL}comfort-usage-trend?offset=${offset}`);
    return res.data;
  }

  async getAllMaintenanceAlerts(userId) {
    const res = await apiClient.get(`${BASE_URL}maintenance/all/${userId}`);
    return res.data;
  }

  async getFleetMaintenanceSummary() {
    const res = await apiClient.get(`${BASE_URL}admin/maintenance-summary`);
    return res.data;
  }

  async getComfortRating() {
    const res = await apiClient.get(`${BASE_URL}comfort-rating`);
    return res.data;
  }

  async getOverallComfortUsage() {
    const res = await apiClient.get(`${BASE_URL}overall-comfort-usage`);
    return res.data;
  }

  async getMTBF() {
    const res = await apiClient.get(`${BASE_URL}mtbf`);
    return res.data;
  }
}

export default new SeatStatsService();