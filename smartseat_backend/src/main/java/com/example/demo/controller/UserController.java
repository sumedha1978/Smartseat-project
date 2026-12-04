package com.example.demo.controller;

import com.example.demo.dto.UserDto;
import com.example.demo.model.Role;
import com.example.demo.model.User;
import com.example.demo.service.UserService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
// removed unused import
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.stream.Collectors;
@CrossOrigin(origins = "*",allowedHeaders = "*")
@RestController
@RequestMapping("/users")
public class UserController {

    @Autowired
    private UserService userService;

    private UserDto toDto(User user) {
        return new UserDto(
            user.getId(),
            user.getEmail(),
            null, // don't expose password to prevent double-hashing
            user.getUsername(),
            
            user.getAge(),
            user.getGender(),
            user.getName(),
            user.getRole().name()
        );
    }

    @PreAuthorize("hasRole('ADMIN') or hasRole('USER')")
    @PostMapping("/adduser")
    public ResponseEntity<UserDto> createUser(@RequestBody User user) {
        if (user.getRole() == null) user.setRole(Role.USER);
        User saved = userService.createUser(user);
        return ResponseEntity.ok(toDto(saved));
    }

    @PreAuthorize("hasRole('ADMIN')")
    @GetMapping("/getusers")
    public ResponseEntity<List<UserDto>> getAllUsers() {
        List<UserDto> result = userService.getAllUsers().stream().map(this::toDto).collect(Collectors.toList());
        return ResponseEntity.ok(result);
    }
    
    @PreAuthorize("hasRole('ADMIN') or hasRole('USER')")
    @GetMapping("/getuser/{id}")
    public ResponseEntity<UserDto> getUserById(@PathVariable Long id) {
        User user = userService.getUserById(id);
        if (user == null) {
            return ResponseEntity.notFound().build();
        }
        return ResponseEntity.ok(toDto(user));
    }



//    @PreAuthorize("hasRole('ADMIN')")
//    @GetMapping("/by-email/{email}")
//    public ResponseEntity<UserDto> getUserByEmail(@PathVariable String email) {
//        User user = userService.getUserByEmail(email);
//        return user == null ? ResponseEntity.notFound().build() : ResponseEntity.ok(toDto(user));
//    }
    @PreAuthorize("hasRole('ADMIN')")
    @PutMapping("/edituser/{id}")
    public ResponseEntity<UserDto> updateUser(@PathVariable Long id, @RequestBody User updatedUser) {
        User user = userService.updateUser(id, updatedUser);
        return ResponseEntity.ok(toDto(user));
    }
    @PreAuthorize("hasRole('ADMIN')")
    @DeleteMapping("/deleteuser/{id}")
    public ResponseEntity<Void> deleteUser(@PathVariable Long id) {
        userService.deleteUser(id);
        return ResponseEntity.noContent().build();
    }
}
