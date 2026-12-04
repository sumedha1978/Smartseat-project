import apiClient from "./apiClient";

class SeatStatusService {
  async getAll() {
    const res = await apiClient.get("/seatpersonalization/all-latest");
    return res.data;
  }
}

export default new SeatStatusService();
