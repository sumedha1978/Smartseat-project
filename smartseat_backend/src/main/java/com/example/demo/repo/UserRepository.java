package com.example.demo.repo;

import com.example.demo.model.User;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface UserRepository extends JpaRepository<User, Long> {
	boolean existsByUsername(String username);
    Optional<User> findByEmail(String email);

    // 🔹 Find user by both email and name
    Optional<User> findByEmailAndUsername(String email, String username);

    // 🔹 Find user by only name
    Optional<User> findByUsername(String username);
}
