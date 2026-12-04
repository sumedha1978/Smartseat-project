import apiClient from "./apiClient";

class SeatService {
  async addSeat(seatData) {
    const res = await apiClient.post("/seats/add", seatData);
    return res.data;
  }

  async getAllSeats() {
    const res = await apiClient.get("/seats/all");
    return res.data;
  }

  async deleteSeat(id) {
    const res = await apiClient.delete(`/seats/${id}`);
    return res.status === 204;
  }
}

export default new SeatService();
