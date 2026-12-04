import apiClient from "./apiClient";

class SeatDataService {
  async getAll() {
    const res = await apiClient.get("/seatdata/all-latest");
    return res.data;
  }

  async getConnectivitySummary() {
    const res = await apiClient.get("/seatdata/connectivity-summary");
    return res.data;
  }
}

export default new SeatDataService();
